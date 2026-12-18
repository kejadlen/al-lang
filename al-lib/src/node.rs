//! Load one AST node from the store's component tables.
//!
//! `show` and `export` both start here (and so does `compile`, which reads
//! the export), so each new node kind is recognized in one place and then
//! handled by a `match` in each consumer.

use crate::db::{Database, Error, Operator, Result};
use crate::name::Name;
use crate::strings::StringOp;

/// One node with its fields, and its children as entity IDs.
#[derive(Debug, Clone, PartialEq, Eq)]
pub enum Node {
    Int(i64),
    Bool(bool),
    Op {
        op: Operator,
        operands: Vec<i64>,
    },
    If {
        condition: i64,
        then_branch: i64,
        else_branch: i64,
    },
    Fn {
        params: Vec<Name>,
        body: i64,
    },
    Var(Name),
    Call {
        callee: i64,
        args: Vec<i64>,
    },
    Let {
        bindings: Vec<(Name, i64)>,
        body: i64,
    },
    Str(String),
    StrOp {
        op: StringOp,
        operands: Vec<i64>,
    },
    /// `[a b c]`: the elements, in order.
    List(Vec<i64>),
    /// `(. list index)`: 1-based, like Lua and Fennel.
    Index {
        list: i64,
        index: i64,
    },
    /// `(# list)`.
    Length(i64),
    /// `(++ a b)`: a new list of `a`'s elements then `b`'s.
    Concat {
        left: i64,
        right: i64,
    },
    /// `(. table :name)`: the value stored under a string key.
    Field {
        table: i64,
        name: Name,
    },
}

impl Database {
    pub(crate) async fn node(&self, entity_id: i64) -> Result<Node> {
        let int: Option<i64> = sqlx::query_scalar("SELECT value FROM literals WHERE entity_id = ?")
            .bind(entity_id)
            .fetch_optional(&self.pool)
            .await?;
        if let Some(value) = int {
            return Ok(Node::Int(value));
        }

        let boolean: Option<i64> =
            sqlx::query_scalar("SELECT value FROM booleans WHERE entity_id = ?")
                .bind(entity_id)
                .fetch_optional(&self.pool)
                .await?;
        if let Some(value) = boolean {
            return Ok(Node::Bool(value != 0));
        }

        let operator: Option<String> =
            sqlx::query_scalar("SELECT operator FROM operations WHERE entity_id = ?")
                .bind(entity_id)
                .fetch_optional(&self.pool)
                .await?;
        if let Some(op) = operator {
            let op = op.parse().map_err(|_| Error::InvalidOperator(op))?;
            let operands = self.children(entity_id).await?;
            return Ok(Node::Op { op, operands });
        }

        let string: Option<String> =
            sqlx::query_scalar("SELECT value FROM strings WHERE entity_id = ?")
                .bind(entity_id)
                .fetch_optional(&self.pool)
                .await?;
        if let Some(value) = string {
            return Ok(Node::Str(value));
        }

        let string_op: Option<String> =
            sqlx::query_scalar("SELECT op FROM string_ops WHERE entity_id = ?")
                .bind(entity_id)
                .fetch_optional(&self.pool)
                .await?;
        if let Some(op) = string_op {
            let op = op.parse().map_err(|_| Error::InvalidStringOp(op))?;
            let operands = self.children(entity_id).await?;
            return Ok(Node::StrOp { op, operands });
        }

        let malformed = || Error::MalformedNode(entity_id);

        if self.has_marker("conditionals", entity_id).await? {
            let [condition, then_branch, else_branch] = self
                .children(entity_id)
                .await?
                .try_into()
                .map_err(|_| malformed())?;
            return Ok(Node::If {
                condition,
                then_branch,
                else_branch,
            });
        }

        if self.has_marker("functions", entity_id).await? {
            let [body] = self
                .children(entity_id)
                .await?
                .try_into()
                .map_err(|_| malformed())?;
            let params = self.names(entity_id).await?;
            return Ok(Node::Fn { params, body });
        }

        if self.has_marker("variables", entity_id).await? {
            let [name] = self
                .names(entity_id)
                .await?
                .try_into()
                .map_err(|_| malformed())?;
            return Ok(Node::Var(name));
        }

        if self.has_marker("calls", entity_id).await? {
            let mut children = self.children(entity_id).await?;
            if children.is_empty() {
                return Err(malformed());
            }
            let callee = children.remove(0);
            return Ok(Node::Call {
                callee,
                args: children,
            });
        }

        if self.has_marker("lets", entity_id).await? {
            let mut values = self.children(entity_id).await?;
            let names = self.names(entity_id).await?;
            if names.is_empty() || values.len() != names.len() + 1 {
                return Err(malformed());
            }
            let body = values.pop().ok_or_else(malformed)?;
            return Ok(Node::Let {
                bindings: names.into_iter().zip(values).collect(),
                body,
            });
        }

        if self.has_marker("lists", entity_id).await? {
            return Ok(Node::List(self.children(entity_id).await?));
        }

        if self.has_marker("indexes", entity_id).await? {
            let [list, index] = self
                .children(entity_id)
                .await?
                .try_into()
                .map_err(|_| malformed())?;
            return Ok(Node::Index { list, index });
        }

        if self.has_marker("lengths", entity_id).await? {
            let [list] = self
                .children(entity_id)
                .await?
                .try_into()
                .map_err(|_| malformed())?;
            return Ok(Node::Length(list));
        }

        if self.has_marker("concats", entity_id).await? {
            let [left, right] = self
                .children(entity_id)
                .await?
                .try_into()
                .map_err(|_| malformed())?;
            return Ok(Node::Concat { left, right });
        }

        if self.has_marker("fields", entity_id).await? {
            let [table] = self
                .children(entity_id)
                .await?
                .try_into()
                .map_err(|_| malformed())?;
            let [name] = self
                .names(entity_id)
                .await?
                .try_into()
                .map_err(|_| malformed())?;
            return Ok(Node::Field { table, name });
        }

        let exists: Option<i64> = sqlx::query_scalar("SELECT id FROM entities WHERE id = ?")
            .bind(entity_id)
            .fetch_optional(&self.pool)
            .await?;
        Err(if exists.is_none() {
            Error::EntityNotFound(entity_id)
        } else {
            Error::NoComponent(entity_id)
        })
    }

    async fn has_marker(&self, table: &str, entity_id: i64) -> Result<bool> {
        // `table` is always one of this module's literal table names.
        let found: Option<i64> = sqlx::query_scalar(&format!(
            "SELECT entity_id FROM {table} WHERE entity_id = ?"
        ))
        .bind(entity_id)
        .fetch_optional(&self.pool)
        .await?;
        Ok(found.is_some())
    }

    async fn children(&self, entity_id: i64) -> Result<Vec<i64>> {
        Ok(sqlx::query_scalar(
            "SELECT child_id FROM children WHERE parent_id = ? ORDER BY position",
        )
        .bind(entity_id)
        .fetch_all(&self.pool)
        .await?)
    }

    async fn names(&self, entity_id: i64) -> Result<Vec<Name>> {
        let names: Vec<String> =
            sqlx::query_scalar("SELECT name FROM names WHERE entity_id = ? ORDER BY position")
                .bind(entity_id)
                .fetch_all(&self.pool)
                .await?;
        names
            .iter()
            .map(|s| s.parse().map_err(Error::from))
            .collect()
    }
}
