//! Render an AST subtree as read-only, Lisp-style text for humans.
//!
//! `(+ 1 2)`, `(if c t e)`, `(fn [n] body)`, `(let [name value ...] body)`, a
//! variable as its bare name, a call as `(callee args...)`, a string as its
//! quoted text, a string operation as `(.. a b)`, a list as `[a b]`, and the
//! list kinds as `(. list i)`, `(# list)`, `(++ a b)`, and `(. table :name)`.
//! List concat is `++` so it never reads as string concat `..`.

use crate::db::{Database, Result};
use crate::node::Node;
use crate::strings::fennel_string;

impl Database {
    pub async fn show(&self, entity_id: i64) -> Result<String> {
        Ok(match self.node(entity_id).await? {
            Node::Int(value) => value.to_string(),
            Node::Bool(value) => value.to_string(),
            Node::Op { op, operands } => {
                format!("({op} {})", self.show_all(&operands).await?.join(" "))
            }
            Node::If {
                condition,
                then_branch,
                else_branch,
            } => format!(
                "(if {})",
                self.show_all(&[condition, then_branch, else_branch])
                    .await?
                    .join(" ")
            ),
            Node::Fn { params, body } => {
                let params: Vec<&str> = params.iter().map(|p| p.as_str()).collect();
                format!(
                    "(fn [{}] {})",
                    params.join(" "),
                    Box::pin(self.show(body)).await?
                )
            }
            Node::Var(name) => name.to_string(),
            Node::Call { callee, args } => {
                let mut parts = vec![Box::pin(self.show(callee)).await?];
                parts.extend(self.show_all(&args).await?);
                format!("({})", parts.join(" "))
            }
            Node::Let { bindings, body } => {
                let mut pairs = Vec::with_capacity(bindings.len());
                for (name, value) in &bindings {
                    pairs.push(format!("{name} {}", Box::pin(self.show(*value)).await?));
                }
                format!(
                    "(let [{}] {})",
                    pairs.join(" "),
                    Box::pin(self.show(body)).await?
                )
            }
            Node::Str(value) => fennel_string(&value),
            Node::StrOp { op, operands } => {
                format!("({op} {})", self.show_all(&operands).await?.join(" "))
            }
            Node::List(elements) => format!("[{}]", self.show_all(&elements).await?.join(" ")),
            Node::Index { list, index } => {
                format!("(. {})", self.show_all(&[list, index]).await?.join(" "))
            }
            Node::Length(list) => format!("(# {})", Box::pin(self.show(list)).await?),
            Node::Concat { left, right } => {
                format!("(++ {})", self.show_all(&[left, right]).await?.join(" "))
            }
            Node::Field { table, name } => {
                format!("(. {} :{name})", Box::pin(self.show(table)).await?)
            }
        })
    }

    async fn show_all(&self, ids: &[i64]) -> Result<Vec<String>> {
        let mut out = Vec::with_capacity(ids.len());
        for &id in ids {
            out.push(Box::pin(self.show(id)).await?);
        }
        Ok(out)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[tokio::test]
    async fn show_variable() -> Result<()> {
        let db = Database::open_in_memory().await?;
        let id = db.insert_variable("compile-node").await?;
        assert_eq!(db.show(id).await?, "compile-node");
        Ok(())
    }

    #[tokio::test]
    async fn show_function() -> Result<()> {
        let db = Database::open_in_memory().await?;
        let x = db.insert_variable("x").await?;
        let y = db.insert_variable("y").await?;
        let sum = db.insert_operation("+", &[x, y]).await?;
        let f = db.insert_function(&["x", "y"], sum).await?;
        assert_eq!(db.show(f).await?, "(fn [x y] (+ x y))");
        let one = db.insert_literal(1).await?;
        let thunk = db.insert_function(&[], one).await?;
        assert_eq!(db.show(thunk).await?, "(fn [] 1)");
        Ok(())
    }

    #[tokio::test]
    async fn show_call() -> Result<()> {
        let db = Database::open_in_memory().await?;
        let f = db.insert_variable("f").await?;
        let one = db.insert_literal(1).await?;
        let t = db.insert_bool(true).await?;
        let call = db.insert_call(f, &[one, t]).await?;
        assert_eq!(db.show(call).await?, "(f 1 true)");
        let nullary = db.insert_call(f, &[]).await?;
        assert_eq!(db.show(nullary).await?, "(f)");
        Ok(())
    }

    #[tokio::test]
    async fn show_let() -> Result<()> {
        let db = Database::open_in_memory().await?;
        let one = db.insert_literal(1).await?;
        let a = db.insert_variable("a").await?;
        let f = db.insert_function(&[], a).await?;
        let b = db.insert_variable("b").await?;
        let call = db.insert_call(b, &[]).await?;
        let id = db.insert_let(&[("a", one), ("b", f)], call).await?;
        assert_eq!(db.show(id).await?, "(let [a 1 b (fn [] a)] (b))");
        Ok(())
    }

    #[tokio::test]
    async fn show_strings() -> Result<()> {
        let db = Database::open_in_memory().await?;
        let a = db.insert_string("a\"b\\c\nd").await?;
        assert_eq!(db.show(a).await?, r#""a\"b\\c\nd""#);
        let n = db.insert_literal(7).await?;
        let s = db.insert_string_operation("int->string", &[n]).await?;
        let cat = db.insert_string_operation("..", &[a, s]).await?;
        assert_eq!(db.show(cat).await?, r#"(.. "a\"b\\c\nd" (int->string 7))"#);
        let q = db.insert_string_operation("string->fennel", &[a]).await?;
        assert_eq!(db.show(q).await?, r#"(string->fennel "a\"b\\c\nd")"#);
        Ok(())
    }

    #[tokio::test]
    async fn show_list_kinds() -> Result<()> {
        let db = Database::open_in_memory().await?;
        let one = db.insert_literal(1).await?;
        let two = db.insert_literal(2).await?;
        let list = db.insert_list(&[one, two]).await?;
        assert_eq!(db.show(list).await?, "[1 2]");
        assert_eq!(db.show(db.insert_list(&[]).await?).await?, "[]");
        assert_eq!(
            db.show(db.insert_index(list, one).await?).await?,
            "(. [1 2] 1)"
        );
        assert_eq!(db.show(db.insert_length(list).await?).await?, "(# [1 2])");
        assert_eq!(
            db.show(db.insert_concat(list, list).await?).await?,
            "(++ [1 2] [1 2])"
        );
        let t = db.insert_variable("t").await?;
        let field = db.insert_field(t, "kind").await?;
        assert_eq!(db.show(field).await?, "(. t :kind)");
        Ok(())
    }
}
