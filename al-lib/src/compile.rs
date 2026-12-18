//! Compile an AST subtree to a Fennel expression.
//!
//! Al adopts Lua 5.4's integer semantics, so `/` becomes Fennel's `//`
//! (floor division, and an error on division by zero).

use crate::db::{Database, Error, Operator, Result};

fn fennel_operator(op: Operator) -> &'static str {
    match op {
        Operator::Add => "+",
        Operator::Sub => "-",
        Operator::Mul => "*",
        Operator::Div => "//",
        Operator::Eq => "=",
        Operator::Ne => "not=",
        Operator::Lt => "<",
        Operator::Gt => ">",
        Operator::Le => "<=",
        Operator::Ge => ">=",
    }
}

impl Database {
    /// Returns a Fennel expression for the subtree rooted at `entity_id`.
    pub async fn compile(&self, entity_id: i64) -> Result<String> {
        let literal: Option<i64> =
            sqlx::query_scalar("SELECT value FROM literals WHERE entity_id = ?")
                .bind(entity_id)
                .fetch_optional(&self.pool)
                .await?;
        if let Some(value) = literal {
            return Ok(value.to_string());
        }

        let boolean: Option<i64> =
            sqlx::query_scalar("SELECT value FROM booleans WHERE entity_id = ?")
                .bind(entity_id)
                .fetch_optional(&self.pool)
                .await?;
        if let Some(value) = boolean {
            return Ok(if value != 0 { "true" } else { "false" }.to_string());
        }

        let operator: Option<String> =
            sqlx::query_scalar("SELECT operator FROM operations WHERE entity_id = ?")
                .bind(entity_id)
                .fetch_optional(&self.pool)
                .await?;
        if let Some(op_str) = operator {
            let op: Operator = op_str.parse().map_err(|_| Error::InvalidOperator(op_str))?;
            let children = self.compile_children(entity_id).await?;
            return Ok(format!("({} {})", fennel_operator(op), children.join(" ")));
        }

        let is_conditional: Option<i64> =
            sqlx::query_scalar("SELECT entity_id FROM conditionals WHERE entity_id = ?")
                .bind(entity_id)
                .fetch_optional(&self.pool)
                .await?;
        if is_conditional.is_some() {
            let children = self.compile_children(entity_id).await?;
            return Ok(format!("(if {})", children.join(" ")));
        }

        let exists: Option<i64> = sqlx::query_scalar("SELECT id FROM entities WHERE id = ?")
            .bind(entity_id)
            .fetch_optional(&self.pool)
            .await?;
        if exists.is_none() {
            return Err(Error::EntityNotFound(entity_id));
        }
        Err(Error::NoComponent(entity_id))
    }

    async fn compile_children(&self, entity_id: i64) -> Result<Vec<String>> {
        let ids: Vec<i64> = sqlx::query_scalar(
            "SELECT child_id FROM children WHERE parent_id = ? ORDER BY position",
        )
        .bind(entity_id)
        .fetch_all(&self.pool)
        .await?;
        let mut out = Vec::with_capacity(ids.len());
        for id in ids {
            out.push(Box::pin(self.compile(id)).await?);
        }
        Ok(out)
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::process::Command;

    /// Runs Fennel source through `fennel --eval`, returning trimmed stdout
    /// or the stderr on failure.
    fn run_fennel(source: &str) -> std::result::Result<String, String> {
        let output = Command::new("fennel")
            .args(["--eval", source])
            .output()
            .expect("fennel must be on PATH (provided by the dev shell)");
        if output.status.success() {
            Ok(String::from_utf8(output.stdout).unwrap().trim().to_string())
        } else {
            Err(String::from_utf8_lossy(&output.stderr).into_owned())
        }
    }

    async fn run(db: &Database, id: i64) -> std::result::Result<String, String> {
        run_fennel(&db.compile(id).await.unwrap())
    }

    async fn binop(db: &Database, op: &str, a: i64, b: i64) -> i64 {
        let a = db.insert_literal(a).await.unwrap();
        let b = db.insert_literal(b).await.unwrap();
        db.insert_operation(op, &[a, b]).await.unwrap()
    }

    #[tokio::test]
    async fn compile_literal() -> Result<()> {
        let db = Database::open_in_memory().await?;
        let id = db.insert_literal(42).await?;
        assert_eq!(db.compile(id).await?, "42");
        assert_eq!(run(&db, id).await, Ok("42".into()));
        Ok(())
    }

    #[tokio::test]
    async fn compile_negative_literal() -> Result<()> {
        let db = Database::open_in_memory().await?;
        let id = db.insert_literal(-7).await?;
        assert_eq!(run(&db, id).await, Ok("-7".into()));
        Ok(())
    }

    #[tokio::test]
    async fn compile_nonexistent_entity() -> Result<()> {
        let db = Database::open_in_memory().await?;
        assert!(matches!(
            db.compile(999).await,
            Err(Error::EntityNotFound(999))
        ));
        Ok(())
    }

    #[tokio::test]
    async fn compile_entity_with_no_component() -> Result<()> {
        let db = Database::open_in_memory().await?;
        sqlx::query("INSERT INTO entities DEFAULT VALUES")
            .execute(&db.pool)
            .await?;
        assert!(matches!(db.compile(1).await, Err(Error::NoComponent(1))));
        Ok(())
    }

    #[tokio::test]
    async fn compile_addition() -> Result<()> {
        let db = Database::open_in_memory().await?;
        let op = binop(&db, "+", 3, 4).await;
        assert_eq!(db.compile(op).await?, "(+ 3 4)");
        assert_eq!(run(&db, op).await, Ok("7".into()));
        Ok(())
    }

    #[tokio::test]
    async fn compile_subtraction() -> Result<()> {
        let db = Database::open_in_memory().await?;
        let op = binop(&db, "-", 10, 3).await;
        assert_eq!(run(&db, op).await, Ok("7".into()));
        Ok(())
    }

    #[tokio::test]
    async fn compile_multiplication() -> Result<()> {
        let db = Database::open_in_memory().await?;
        let op = binop(&db, "*", 6, 7).await;
        assert_eq!(run(&db, op).await, Ok("42".into()));
        Ok(())
    }

    #[tokio::test]
    async fn compile_division() -> Result<()> {
        let db = Database::open_in_memory().await?;
        let op = binop(&db, "/", 10, 3).await;
        assert_eq!(db.compile(op).await?, "(// 10 3)");
        assert_eq!(run(&db, op).await, Ok("3".into()));
        Ok(())
    }

    #[tokio::test]
    async fn compile_negative_division_floors() -> Result<()> {
        let db = Database::open_in_memory().await?;
        let op = binop(&db, "/", -7, 2).await;
        assert_eq!(run(&db, op).await, Ok("-4".into()));
        Ok(())
    }

    #[tokio::test]
    async fn compile_division_by_zero() -> Result<()> {
        let db = Database::open_in_memory().await?;
        let op = binop(&db, "/", 10, 0).await;
        let err = run(&db, op).await.unwrap_err();
        assert!(err.contains("divide by zero"), "stderr: {err}");
        Ok(())
    }

    #[tokio::test]
    async fn compile_nested_expression() -> Result<()> {
        // (+ (* 2 3) 1) = 7
        let db = Database::open_in_memory().await?;
        let mul = binop(&db, "*", 2, 3).await;
        let one = db.insert_literal(1).await?;
        let add = db.insert_operation("+", &[mul, one]).await?;
        assert_eq!(db.compile(add).await?, "(+ (* 2 3) 1)");
        assert_eq!(run(&db, add).await, Ok("7".into()));
        Ok(())
    }

    #[tokio::test]
    async fn compile_bool_literals() -> Result<()> {
        let db = Database::open_in_memory().await?;
        let t = db.insert_bool(true).await?;
        let f = db.insert_bool(false).await?;
        assert_eq!(db.compile(t).await?, "true");
        assert_eq!(db.compile(f).await?, "false");
        assert_eq!(run(&db, t).await, Ok("true".into()));
        assert_eq!(run(&db, f).await, Ok("false".into()));
        Ok(())
    }

    #[tokio::test]
    async fn compile_comparisons() -> Result<()> {
        let db = Database::open_in_memory().await?;
        let cases = [
            ("==", 5, 5, "=", "true"),
            ("==", 5, 3, "=", "false"),
            ("!=", 5, 3, "not=", "true"),
            ("<", 3, 5, "<", "true"),
            (">", 5, 3, ">", "true"),
            ("<=", 5, 5, "<=", "true"),
            (">=", 3, 5, ">=", "false"),
        ];
        for (op, a, b, fennel_op, expected) in cases {
            let id = binop(&db, op, a, b).await;
            assert_eq!(db.compile(id).await?, format!("({fennel_op} {a} {b})"));
            assert_eq!(run(&db, id).await, Ok(expected.into()), "{op} {a} {b}");
        }
        Ok(())
    }

    #[tokio::test]
    async fn compile_if_true_branch() -> Result<()> {
        let db = Database::open_in_memory().await?;
        let cond = db.insert_bool(true).await?;
        let t = db.insert_literal(42).await?;
        let e = db.insert_literal(0).await?;
        let id = db.insert_if(cond, t, e).await?;
        assert_eq!(db.compile(id).await?, "(if true 42 0)");
        assert_eq!(run(&db, id).await, Ok("42".into()));
        Ok(())
    }

    #[tokio::test]
    async fn compile_if_false_branch() -> Result<()> {
        let db = Database::open_in_memory().await?;
        let cond = db.insert_bool(false).await?;
        let t = db.insert_literal(42).await?;
        let e = db.insert_literal(0).await?;
        let id = db.insert_if(cond, t, e).await?;
        assert_eq!(run(&db, id).await, Ok("0".into()));
        Ok(())
    }

    #[tokio::test]
    async fn compile_if_with_comparison_condition() -> Result<()> {
        // (if (< 3 5) (+ 10 20) 0) => 30
        let db = Database::open_in_memory().await?;
        let cond = binop(&db, "<", 3, 5).await;
        let then_val = binop(&db, "+", 10, 20).await;
        let else_val = db.insert_literal(0).await?;
        let id = db.insert_if(cond, then_val, else_val).await?;
        assert_eq!(db.compile(id).await?, "(if (< 3 5) (+ 10 20) 0)");
        assert_eq!(run(&db, id).await, Ok("30".into()));
        Ok(())
    }
}
