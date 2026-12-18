//! Serialize a subtree as a Fennel table literal.
//!
//! See "Contracts" in docs/plans/2026-12-18-bootstrap-design.md.

use crate::db::{Database, Result};
use crate::name::Name;
use crate::node::Node;
use crate::strings::fennel_string;

/// `["a" "b"]`. Names are kebab-case, so they need no escaping.
fn name_list(names: &[&Name]) -> String {
    let quoted: Vec<String> = names.iter().map(|n| format!("\"{n}\"")).collect();
    format!("[{}]", quoted.join(" "))
}

/// How an integer is written. Lua reads `9223372036854775808` as a float
/// before negating it, so the smallest integer is written as a subtraction,
/// which Lua evaluates on integers. The importer reads this spelling.
fn int_literal(v: i64) -> String {
    if v == i64::MIN {
        "(- -9223372036854775807 1)".to_string()
    } else {
        v.to_string()
    }
}

impl Database {
    /// Returns the subtree rooted at `entity_id` as a Fennel table literal.
    ///
    /// Every node has `:kind`. Leaves (`:int`, `:bool`, `:var`) have no
    /// `:children`; literals carry `:value` and variables carry `:name`.
    /// The other kinds have positional `:children` in the store's order:
    ///
    /// - `:op` carries `:op`; its children are the operands.
    /// - `:if` has children condition, then, else.
    /// - `:fn` carries `:params`, a sequence of names; its child is the body.
    /// - `:call` has the callee, then the arguments.
    /// - `:str` is a leaf; `:value` is the string.
    /// - `:strop` carries `:op` (`".."`, `"int->string"`, or
    ///   `"string->fennel"`); its children are the operands.
    /// - `:let` carries `:names`; its children are one value per name, in
    ///   the same order, then the body.
    /// - `:list` has the elements as children.
    /// - `:index` has children list, index (1-based).
    /// - `:length` has the list as its one child.
    /// - `:concat` has children left, right.
    /// - `:field` carries `:name`, the key; its child is the table.
    ///
    /// The layout keeps an edit's diff to the nodes it touched. Each line
    /// is a leaf, a node's head ending in `:children [`, the `]}` that
    /// closes one node, or a comment naming a `:let` child (`; NAME` before
    /// each value, `; in` before the body). A node with no children is one
    /// line, ending `:children []}`. Nothing is indented, so no line's text
    /// depends on where its node sits: wrapping a node in a new one only
    /// adds the new node's lines, and changing a field changes only that
    /// node's own lines.
    pub async fn export(&self, entity_id: i64) -> Result<String> {
        let mut out = String::new();
        self.export_node(entity_id, &mut out).await?;
        Ok(out)
    }

    async fn export_node(&self, entity_id: i64, out: &mut String) -> Result<()> {
        // A comment line before each child, for kinds whose children are
        // hard to tell apart without indentation.
        let mut labels: Vec<String> = Vec::new();
        let (head, children) = match self.node(entity_id).await? {
            Node::Int(v) => {
                out.push_str(&format!("{{:kind :int :value {}}}", int_literal(v)));
                return Ok(());
            }
            Node::Bool(v) => {
                out.push_str(&format!("{{:kind :bool :value {v}}}"));
                return Ok(());
            }
            Node::Str(v) => {
                out.push_str(&format!("{{:kind :str :value {}}}", fennel_string(&v)));
                return Ok(());
            }
            Node::StrOp { op, operands } => (format!("{{:kind :strop :op \"{op}\""), operands),
            Node::Var(name) => {
                out.push_str(&format!("{{:kind :var :name \"{name}\"}}"));
                return Ok(());
            }
            // Operators are from a fixed CHECK list, so need no escaping.
            Node::Op { op, operands } => (format!("{{:kind :op :op \"{op}\""), operands),
            Node::If {
                condition,
                then_branch,
                else_branch,
            } => (
                "{:kind :if".to_string(),
                vec![condition, then_branch, else_branch],
            ),
            Node::Fn { params, body } => {
                let params: Vec<&Name> = params.iter().collect();
                (
                    format!("{{:kind :fn :params {}", name_list(&params)),
                    vec![body],
                )
            }
            Node::Call { callee, args } => (
                "{:kind :call".to_string(),
                std::iter::once(callee).chain(args).collect(),
            ),
            Node::Let { bindings, body } => {
                let names: Vec<&Name> = bindings.iter().map(|(name, _)| name).collect();
                labels = names
                    .iter()
                    .map(|name| format!("; {name}"))
                    .chain(std::iter::once("; in".to_string()))
                    .collect();
                (
                    format!("{{:kind :let :names {}", name_list(&names)),
                    bindings
                        .iter()
                        .map(|(_, value)| *value)
                        .chain(std::iter::once(body))
                        .collect(),
                )
            }
            Node::List(elements) => ("{:kind :list".to_string(), elements),
            Node::Index { list, index } => ("{:kind :index".to_string(), vec![list, index]),
            Node::Length(list) => ("{:kind :length".to_string(), vec![list]),
            Node::Concat { left, right } => ("{:kind :concat".to_string(), vec![left, right]),
            Node::Field { table, name } => {
                (format!("{{:kind :field :name \"{name}\""), vec![table])
            }
        };

        out.push_str(&head);
        if children.is_empty() {
            out.push_str(" :children []}");
            return Ok(());
        }
        out.push_str(" :children [");
        for (i, child) in children.into_iter().enumerate() {
            out.push('\n');
            if let Some(label) = labels.get(i) {
                out.push_str(label);
                out.push('\n');
            }
            Box::pin(self.export_node(child, out)).await?;
        }
        out.push_str("\n]}");
        Ok(())
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::db::Error;
    use std::io::Write;
    use std::process::{Command, Stdio};

    /// Load `src` with fennel and print the table as Lua-ish canonical text.
    fn fennel_eval(src: &str, expr: &str) -> String {
        let script = format!("(local t {src})\n(print {expr})");
        let mut child = Command::new("fennel")
            .arg("-")
            .stdin(Stdio::piped())
            .stdout(Stdio::piped())
            .stderr(Stdio::piped())
            .spawn()
            .expect("fennel on PATH");
        child
            .stdin
            .take()
            .unwrap()
            .write_all(script.as_bytes())
            .unwrap();
        let out = child.wait_with_output().unwrap();
        assert!(
            out.status.success(),
            "fennel failed: {}",
            String::from_utf8_lossy(&out.stderr)
        );
        String::from_utf8(out.stdout).unwrap().trim().to_string()
    }

    #[tokio::test]
    async fn export_int() -> Result<()> {
        let db = Database::open_in_memory().await?;
        let id = db.insert_literal(-7).await?;
        let s = db.export(id).await?;
        assert_eq!(s, "{:kind :int :value -7}");
        assert_eq!(fennel_eval(&s, "(.. t.kind \" \" t.value)"), "int -7");
        assert_eq!(fennel_eval(&s, "(tostring t.children)"), "nil");
        Ok(())
    }

    #[tokio::test]
    async fn export_bool() -> Result<()> {
        let db = Database::open_in_memory().await?;
        let t = db.insert_bool(true).await?;
        let f = db.insert_bool(false).await?;
        let st = db.export(t).await?;
        let sf = db.export(f).await?;
        assert_eq!(st, "{:kind :bool :value true}");
        assert_eq!(sf, "{:kind :bool :value false}");
        assert_eq!(fennel_eval(&sf, "(tostring t.value)"), "false");
        assert_eq!(fennel_eval(&sf, "(tostring t.children)"), "nil");
        Ok(())
    }

    #[tokio::test]
    async fn export_operator_keeps_child_order() -> Result<()> {
        let db = Database::open_in_memory().await?;
        let a = db.insert_literal(10).await?;
        let b = db.insert_literal(3).await?;
        let op = db.insert_operation("-", &[a, b]).await?;
        let s = db.export(op).await?;
        assert_eq!(
            fennel_eval(
                &s,
                "(.. t.kind t.op (length t.children) (. t.children 1 :value) (. t.children 2 :value))"
            ),
            "op-2103"
        );
        Ok(())
    }

    #[tokio::test]
    async fn export_conditional_matches_design_example() -> Result<()> {
        let db = Database::open_in_memory().await?;
        let one_a = db.insert_literal(1).await?;
        let one_b = db.insert_literal(1).await?;
        let eq = db.insert_operation("==", &[one_a, one_b]).await?;
        let then = db.insert_literal(42).await?;
        let els = db.insert_literal(0).await?;
        let root = db.insert_if(eq, then, els).await?;
        let s = db.export(root).await?;
        let expected = r#"{:kind :if :children [
{:kind :op :op "==" :children [
{:kind :int :value 1}
{:kind :int :value 1}
]}
{:kind :int :value 42}
{:kind :int :value 0}
]}"#;
        assert_eq!(s, expected);
        assert_eq!(
            fennel_eval(
                &s,
                "(.. t.kind (length t.children) (. t.children 1 :op) (. t.children 2 :value) (. t.children 3 :value))"
            ),
            "if3==420"
        );
        Ok(())
    }

    #[tokio::test]
    async fn export_nonexistent_entity() -> Result<()> {
        let db = Database::open_in_memory().await?;
        assert!(matches!(
            db.export(99).await,
            Err(Error::EntityNotFound(99))
        ));
        Ok(())
    }

    #[tokio::test]
    async fn export_entity_with_no_component() -> Result<()> {
        let db = Database::open_in_memory().await?;
        sqlx::query("INSERT INTO entities DEFAULT VALUES")
            .execute(&db.pool)
            .await?;
        assert!(matches!(db.export(1).await, Err(Error::NoComponent(1))));
        Ok(())
    }

    #[tokio::test]
    async fn export_malformed_nodes_error() -> Result<()> {
        // A call with no callee and a field with no table or name.
        for table in ["calls", "fields"] {
            let db = Database::open_in_memory().await?;
            sqlx::query("INSERT INTO entities DEFAULT VALUES")
                .execute(&db.pool)
                .await?;
            sqlx::query(&format!("INSERT INTO {table} (entity_id) VALUES (1)"))
                .execute(&db.pool)
                .await?;
            assert!(
                matches!(db.export(1).await, Err(Error::MalformedNode(1))),
                "{table}"
            );
        }
        Ok(())
    }

    #[tokio::test]
    async fn export_var() -> Result<()> {
        let db = Database::open_in_memory().await?;
        let id = db.insert_variable("compile-node").await?;
        let s = db.export(id).await?;
        assert_eq!(s, r#"{:kind :var :name "compile-node"}"#);
        assert_eq!(
            fennel_eval(&s, "(.. t.kind \" \" t.name \" \" (tostring t.children))"),
            "var compile-node nil"
        );
        Ok(())
    }

    #[tokio::test]
    async fn export_fn() -> Result<()> {
        let db = Database::open_in_memory().await?;
        let y = db.insert_variable("y").await?;
        let f = db.insert_function(&["x", "y"], y).await?;
        let s = db.export(f).await?;
        assert_eq!(
            s,
            r#"{:kind :fn :params ["x" "y"] :children [
{:kind :var :name "y"}
]}"#
        );
        assert_eq!(
            fennel_eval(
                &s,
                "(.. t.kind (length t.params) (. t.params 1) (. t.params 2) (length t.children) (. t.children 1 :name))"
            ),
            "fn2xy1y"
        );

        let one = db.insert_literal(1).await?;
        let thunk = db.insert_function(&[], one).await?;
        let s = db.export(thunk).await?;
        assert!(s.starts_with("{:kind :fn :params [] :children [\n"), "{s}");
        assert_eq!(fennel_eval(&s, "(length t.params)"), "0");
        Ok(())
    }

    #[tokio::test]
    async fn export_call() -> Result<()> {
        let db = Database::open_in_memory().await?;
        let f = db.insert_variable("f").await?;
        let one = db.insert_literal(1).await?;
        let two = db.insert_literal(2).await?;
        let call = db.insert_call(f, &[one, two]).await?;
        let s = db.export(call).await?;
        assert_eq!(
            s,
            r#"{:kind :call :children [
{:kind :var :name "f"}
{:kind :int :value 1}
{:kind :int :value 2}
]}"#
        );
        assert_eq!(
            fennel_eval(
                &s,
                "(.. t.kind (length t.children) (. t.children 1 :name) (. t.children 3 :value))"
            ),
            "call3f2"
        );
        Ok(())
    }

    #[tokio::test]
    async fn export_let() -> Result<()> {
        let db = Database::open_in_memory().await?;
        let one = db.insert_literal(1).await?;
        let two = db.insert_literal(2).await?;
        let a = db.insert_variable("a").await?;
        let id = db.insert_let(&[("a", one), ("b", two)], a).await?;
        let s = db.export(id).await?;
        assert_eq!(
            s,
            r#"{:kind :let :names ["a" "b"] :children [
; a
{:kind :int :value 1}
; b
{:kind :int :value 2}
; in
{:kind :var :name "a"}
]}"#
        );
        // Value i pairs with name i; the body follows the last value.
        assert_eq!(
            fennel_eval(
                &s,
                "(.. (. t.names 1) (. t.children 1 :value) (. t.names 2) (. t.children 2 :value) (. t.children (+ 1 (length t.names)) :kind))"
            ),
            "a1b2var"
        );
        Ok(())
    }

    #[tokio::test]
    async fn export_writes_the_smallest_integer_so_lua_reads_an_integer() -> Result<()> {
        let db = Database::open_in_memory().await?;
        let id = db.insert_literal(i64::MIN).await?;
        let out = db.export(id).await?;
        assert_eq!(out, "{:kind :int :value (- -9223372036854775807 1)}");
        assert_eq!(
            fennel_eval(&out, "(.. t.value \" \" (math.type t.value))"),
            "-9223372036854775808 integer"
        );
        Ok(())
    }
    #[tokio::test]
    async fn export_string_round_trips() -> Result<()> {
        let db = Database::open_in_memory().await?;
        for s in [
            "",
            "plain",
            "say \"hi\"",
            "a\\b",
            "l1\nl2",
            "\r\t\u{1}7",
            "caf\u{e9}",
        ] {
            let id = db.insert_string(s).await?;
            let out = db.export(id).await?;
            assert!(out.starts_with("{:kind :str :value \""), "{out}");
            // Compare bytes so control characters and whitespace are exact.
            let bytes: Vec<String> = s.bytes().map(|b| b.to_string()).collect();
            assert_eq!(
                fennel_eval(
                    &out,
                    "(table.concat [(string.byte (.. t.value) 1 -1)] \",\")"
                ),
                bytes.join(","),
                "{s:?}"
            );
            assert_eq!(fennel_eval(&out, "(tostring t.children)"), "nil");
        }
        let id = db.insert_string("a\"b\\c\nd").await?;
        assert_eq!(db.export(id).await?, r#"{:kind :str :value "a\"b\\c\nd"}"#);
        Ok(())
    }

    #[tokio::test]
    async fn export_string_operation() -> Result<()> {
        let db = Database::open_in_memory().await?;
        let a = db.insert_string("a").await?;
        let n = db.insert_literal(1).await?;
        let s = db.insert_string_operation("int->string", &[n]).await?;
        let cat = db.insert_string_operation("..", &[a, s]).await?;
        let out = db.export(cat).await?;
        assert_eq!(
            out,
            r#"{:kind :strop :op ".." :children [
{:kind :str :value "a"}
{:kind :strop :op "int->string" :children [
{:kind :int :value 1}
]}
]}"#
        );
        assert_eq!(
            fennel_eval(
                &out,
                "(.. t.kind t.op (. t.children 1 :value) (. t.children 2 :op))"
            ),
            "strop..aint->string"
        );
        Ok(())
    }

    #[tokio::test]
    async fn export_list_kinds() -> Result<()> {
        let db = Database::open_in_memory().await?;
        let one = db.insert_literal(1).await?;
        let two = db.insert_literal(2).await?;
        let list = db.insert_list(&[one, two]).await?;
        let s = db.export(list).await?;
        assert_eq!(
            s,
            "{:kind :list :children [\n{:kind :int :value 1}\n{:kind :int :value 2}\n]}"
        );
        assert_eq!(fennel_eval(&s, "(length t.children)"), "2");
        let empty = db.insert_list(&[]).await?;
        let s = db.export(empty).await?;
        assert_eq!(s, "{:kind :list :children []}");
        assert_eq!(fennel_eval(&s, "(.. t.kind (length t.children))"), "list0");

        let index = db.insert_index(list, one).await?;
        let s = db.export(index).await?;
        assert_eq!(
            fennel_eval(
                &s,
                "(.. t.kind (. t.children 1 :kind) (. t.children 2 :value))"
            ),
            "indexlist1"
        );
        let length = db.insert_length(list).await?;
        let s = db.export(length).await?;
        assert_eq!(
            fennel_eval(&s, "(.. t.kind (length t.children))"),
            "length1"
        );
        let concat = db.insert_concat(list, empty).await?;
        let s = db.export(concat).await?;
        assert_eq!(
            fennel_eval(&s, "(.. t.kind (. t.children 2 :kind))"),
            "concatlist"
        );
        let t = db.insert_variable("t").await?;
        let field = db.insert_field(t, "children").await?;
        let s = db.export(field).await?;
        assert_eq!(
            fennel_eval(&s, "(.. t.kind t.name (. t.children 1 :name))"),
            "fieldchildrent"
        );
        Ok(())
    }

    /// The lines `new` adds to `old`, sorted, or `None` when `new` drops or
    /// changes a line of `old`, which is when `old` isn't a subsequence of
    /// `new`.
    fn added_lines<'a>(old: &str, new: &'a str) -> Option<Vec<&'a str>> {
        let mut old = old.lines().peekable();
        let mut added = Vec::new();
        for line in new.lines() {
            if old.peek() == Some(&line) {
                old.next();
            } else {
                added.push(line);
            }
        }
        added.sort_unstable();
        old.peek().is_none().then_some(added)
    }

    #[tokio::test]
    async fn wrapping_a_node_only_adds_the_new_nodes_lines() -> Result<()> {
        // (let [x (+ 1 2)] (f x (- 3 4))), wrapping (+ 1 2), (- 3 4), and
        // the call, in each of an if's three positions.
        let tree = r#"{:kind :let :names ["x"] :children [
; x
{:kind :op :op "+" :children [
{:kind :int :value 1}
{:kind :int :value 2}
]}
; in
{:kind :call :children [
{:kind :var :name "f"}
{:kind :var :name "x"}
{:kind :op :op "-" :children [
{:kind :int :value 3}
{:kind :int :value 4}
]}
]}
]}"#;
        let new_lines = [
            "{:kind :if :children [",
            "{:kind :bool :value true}",
            "{:kind :int :value 0}",
            "]}",
        ];
        for target in ["op +", "op -", "call"] {
            for position in 0..3 {
                let db = Database::open_in_memory().await?;
                let root = db.import(tree).await.unwrap();
                assert_eq!(db.export(root).await?, tree);
                let outline = db.outline(root, None).await?;
                let line = outline.lines().find(|l| l.ends_with(target)).unwrap();
                let x: i64 = line.split_whitespace().next().unwrap().parse().unwrap();
                let [(parent, at)] = db.parents(x).await.unwrap()[..] else {
                    panic!("{target} has one parent");
                };
                let mut children = vec![db.insert_bool(true).await?, db.insert_literal(0).await?];
                children.insert(position, x);
                let wrapper = db.insert_if(children[0], children[1], children[2]).await?;
                db.set_child(parent, at, wrapper).await.unwrap();

                let wrapped = db.export(root).await?;
                let mut expected = new_lines.to_vec();
                expected.sort_unstable();
                assert_eq!(
                    added_lines(tree, &wrapped),
                    Some(expected),
                    "{target} at {position}:\n{wrapped}"
                );
            }
        }
        Ok(())
    }
}
