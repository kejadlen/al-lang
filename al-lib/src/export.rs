//! Serialize a subtree as a Fennel table literal.
//!
//! See "Contracts (milestone 1)" in docs/plans/2026-12-18-bootstrap-design.md.

use crate::db::{Database, Error, Result};

impl Database {
    /// Returns the subtree rooted at `entity_id` as a Fennel table literal.
    ///
    /// Every node has `:kind` (`:int`, `:bool`, `:op`, `:if`). Leaves carry
    /// `:value` and no `:children`; operators carry `:op`; children are
    /// positional, in the store's `children` order.
    pub async fn export(&self, entity_id: i64) -> Result<String> {
        let mut out = String::new();
        self.export_node(entity_id, 0, &mut out).await?;
        Ok(out)
    }

    async fn export_node(&self, entity_id: i64, indent: usize, out: &mut String) -> Result<()> {
        let int: Option<i64> = sqlx::query_scalar("SELECT value FROM literals WHERE entity_id = ?")
            .bind(entity_id)
            .fetch_optional(&self.pool)
            .await?;
        if let Some(v) = int {
            out.push_str(&format!("{{:kind :int :value {v}}}"));
            return Ok(());
        }

        let boolean: Option<i64> =
            sqlx::query_scalar("SELECT value FROM booleans WHERE entity_id = ?")
                .bind(entity_id)
                .fetch_optional(&self.pool)
                .await?;
        if let Some(v) = boolean {
            let v = if v != 0 { "true" } else { "false" };
            out.push_str(&format!("{{:kind :bool :value {v}}}"));
            return Ok(());
        }

        let op: Option<String> =
            sqlx::query_scalar("SELECT operator FROM operations WHERE entity_id = ?")
                .bind(entity_id)
                .fetch_optional(&self.pool)
                .await?;
        let head = if let Some(op) = op {
            // Operators are from a fixed CHECK list, so need no escaping.
            format!("{{:kind :op :op \"{op}\"")
        } else {
            let cond: Option<i64> =
                sqlx::query_scalar("SELECT entity_id FROM conditionals WHERE entity_id = ?")
                    .bind(entity_id)
                    .fetch_optional(&self.pool)
                    .await?;
            if cond.is_some() {
                "{:kind :if".to_string()
            } else {
                let exists: Option<i64> =
                    sqlx::query_scalar("SELECT id FROM entities WHERE id = ?")
                        .bind(entity_id)
                        .fetch_optional(&self.pool)
                        .await?;
                return Err(if exists.is_none() {
                    Error::EntityNotFound(entity_id)
                } else {
                    Error::NoComponent(entity_id)
                });
            }
        };

        let children: Vec<i64> = sqlx::query_scalar(
            "SELECT child_id FROM children WHERE parent_id = ? ORDER BY position",
        )
        .bind(entity_id)
        .fetch_all(&self.pool)
        .await?;

        out.push_str(&head);
        out.push('\n');
        out.push_str(&" ".repeat(indent + 1));
        out.push_str(":children [");
        for (i, child) in children.iter().enumerate() {
            if i > 0 {
                out.push('\n');
                out.push_str(&" ".repeat(indent + 12));
            }
            Box::pin(self.export_node(*child, indent + 12, out)).await?;
        }
        out.push_str("]}");
        Ok(())
    }
}

#[cfg(test)]
mod tests {
    use super::*;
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
        let expected = r#"{:kind :if
 :children [{:kind :op :op "=="
             :children [{:kind :int :value 1}
                        {:kind :int :value 1}]}
            {:kind :int :value 42}
            {:kind :int :value 0}]}"#;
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
}
