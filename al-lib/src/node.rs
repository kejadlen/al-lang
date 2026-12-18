//! Load one AST node from the store's component tables.
//!
//! `export` reads every node through here, and `compile` and `show` read
//! the export, so each new node kind is recognized in one place in Rust.
//!
//! There are two families of kinds. Al's original kinds (`op`, `fn`, `var`,
//! `let`, `strop`, `index`, `concat`, `field`) have Al's semantics: names
//! compile with an `al-` prefix and every `let` is recursive. The
//! Fennel-form kinds have Fennel's semantics, and each is named for the
//! Fennel form it is. `int`, `bool`, `str`, `if`, `call`, `list`, and
//! `length` already meant what Fennel means, so both families share them.
//! Three Fennel forms are spelled `fennel-fn`, `fennel-let`, and
//! `fennel-var` while Al's `fn`, `let`, and `var` still exist.

use crate::db::{Database, Error, Operator, Result};
use crate::name::Name;
use crate::operator::FennelOp;
use crate::strings::StringOp;
use crate::symbol::Symbol;

/// One node with its fields, and its children as entity IDs.
#[derive(Debug, Clone, PartialEq, Eq)]
pub enum Node {
    Int(i64),
    Bool(bool),
    Op {
        op: Operator,
        operands: Vec<i64>,
    },
    /// `(if c1 t1 c2 t2 ... else)`: conditions and branches in pairs, then
    /// an optional else, as in Fennel. Al's original `if` is the
    /// three-child case.
    If(Vec<i64>),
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
    /// `[a b c]`: the elements, in order. A Fennel sequence table.
    List(Vec<i64>),
    /// `(. list index)`: 1-based, like Lua and Fennel.
    Index {
        list: i64,
        index: i64,
    },
    /// `(length list)`.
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

    // The Fennel-form kinds.
    /// `nil`.
    Nil,
    /// A symbol, such as `n` or `table.insert`.
    Sym(Symbol),
    /// `(fn name [params...] body...)`, the name optional.
    FennelFn {
        name: Option<Symbol>,
        params: Vec<Symbol>,
        body: Vec<i64>,
    },
    /// `(let [name value ...] body...)`, bound in order.
    FennelLet {
        bindings: Vec<(Symbol, i64)>,
        body: Vec<i64>,
    },
    /// `(do body...)`.
    Do(Vec<i64>),
    /// `(local name value)`.
    Local {
        name: Symbol,
        value: i64,
    },
    /// `(var name value)`.
    FennelVar {
        name: Symbol,
        value: i64,
    },
    /// `(set target value)`; the target is a `Sym` or a `Dot`.
    Set {
        target: i64,
        value: i64,
    },
    /// `(each [names... iterator] body...)`.
    Each {
        names: Vec<Symbol>,
        iterator: i64,
        body: Vec<i64>,
    },
    /// `(for [name start stop step] body...)`.
    For {
        name: Symbol,
        start: i64,
        stop: i64,
        step: i64,
        body: Vec<i64>,
    },
    /// `{key value ...}` with string keys, in the store's order.
    Table(Vec<(String, i64)>),
    /// `(. table key...)`.
    Dot {
        table: i64,
        keys: Vec<i64>,
    },
    /// `(op operands...)` for a Fennel operator.
    FennelOp {
        op: FennelOp,
        operands: Vec<i64>,
    },
}

impl Node {
    /// The kind's name as `:kind` in the export.
    pub fn kind_name(&self) -> &'static str {
        match self {
            Node::Int(_) => "int",
            Node::Bool(_) => "bool",
            Node::Op { .. } => "op",
            Node::If(_) => "if",
            Node::Fn { .. } => "fn",
            Node::Var(_) => "var",
            Node::Call { .. } => "call",
            Node::Let { .. } => "let",
            Node::Str(_) => "str",
            Node::StrOp { .. } => "strop",
            Node::List(_) => "list",
            Node::Index { .. } => "index",
            Node::Length(_) => "length",
            Node::Concat { .. } => "concat",
            Node::Field { .. } => "field",
            Node::Nil => "nil",
            Node::Sym(_) => "sym",
            Node::FennelFn { .. } => "fennel-fn",
            Node::FennelLet { .. } => "fennel-let",
            Node::Do(_) => "do",
            Node::Local { .. } => "local",
            Node::FennelVar { .. } => "fennel-var",
            Node::Set { .. } => "set",
            Node::Each { .. } => "each",
            Node::For { .. } => "for",
            Node::Table(_) => "table",
            Node::Dot { .. } => ".",
            Node::FennelOp { op, .. } => op.as_str(),
        }
    }

    /// The node's children in store order, as `export` lists them.
    pub fn children(&self) -> Vec<i64> {
        let then = |first: &[i64], rest: &[i64]| -> Vec<i64> {
            first.iter().chain(rest).copied().collect()
        };
        match self {
            Node::Int(_)
            | Node::Bool(_)
            | Node::Str(_)
            | Node::Var(_)
            | Node::Nil
            | Node::Sym(_) => Vec::new(),
            Node::Op { operands, .. }
            | Node::StrOp { operands, .. }
            | Node::FennelOp { operands, .. } => operands.clone(),
            Node::If(children) | Node::List(children) | Node::Do(children) => children.clone(),
            Node::Fn { body, .. } => vec![*body],
            Node::Call { callee, args } => then(&[*callee], args),
            Node::Let { bindings, body } => bindings
                .iter()
                .map(|(_, value)| *value)
                .chain(std::iter::once(*body))
                .collect(),
            Node::Index { list, index } => vec![*list, *index],
            Node::Length(list) => vec![*list],
            Node::Concat { left, right } => vec![*left, *right],
            Node::Field { table, .. } => vec![*table],
            Node::FennelFn { body, .. } => body.clone(),
            Node::FennelLet { bindings, body } => bindings
                .iter()
                .map(|(_, value)| *value)
                .chain(body.iter().copied())
                .collect(),
            Node::Local { value, .. } | Node::FennelVar { value, .. } => vec![*value],
            Node::Set { target, value } => vec![*target, *value],
            Node::Each { iterator, body, .. } => then(&[*iterator], body),
            Node::For {
                start,
                stop,
                step,
                body,
                ..
            } => then(&[*start, *stop, *step], body),
            Node::Table(entries) => entries.iter().map(|(_, value)| *value).collect(),
            Node::Dot { table, keys } => then(&[*table], keys),
        }
    }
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

        let fennel_op: Option<String> =
            sqlx::query_scalar("SELECT operator FROM fennel_operators WHERE entity_id = ?")
                .bind(entity_id)
                .fetch_optional(&self.pool)
                .await?;
        if let Some(op) = fennel_op {
            let op = op.parse().map_err(|_| Error::InvalidFennelOp(op))?;
            let operands = self.children(entity_id).await?;
            return Ok(Node::FennelOp { op, operands });
        }

        // A row with a NULL name is an anonymous function, so the outer
        // Option says whether the row exists.
        let fennel_fn: Option<Option<String>> =
            sqlx::query_scalar("SELECT name FROM fennel_fns WHERE entity_id = ?")
                .bind(entity_id)
                .fetch_optional(&self.pool)
                .await?;
        if let Some(name) = fennel_fn {
            let name = name.as_deref().map(Symbol::binding).transpose()?;
            let params = self.bindings(entity_id).await?;
            let body = self.children(entity_id).await?;
            return Ok(Node::FennelFn { name, params, body });
        }

        let malformed = || Error::MalformedNode(entity_id);

        if self.has_marker("conditionals", entity_id).await? {
            let children = self.children(entity_id).await?;
            if children.len() < 2 {
                return Err(malformed());
            }
            return Ok(Node::If(children));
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

        if self.has_marker("nils", entity_id).await? {
            return Ok(Node::Nil);
        }

        if self.has_marker("syms", entity_id).await? {
            let [name] = self
                .strings(entity_id)
                .await?
                .try_into()
                .map_err(|_| malformed())?;
            return Ok(Node::Sym(Symbol::reference(&name)?));
        }

        if self.has_marker("fennel_lets", entity_id).await? {
            let mut children = self.children(entity_id).await?;
            let names = self.bindings(entity_id).await?;
            if names.is_empty() || children.len() <= names.len() {
                return Err(malformed());
            }
            let body = children.split_off(names.len());
            return Ok(Node::FennelLet {
                bindings: names.into_iter().zip(children).collect(),
                body,
            });
        }

        if self.has_marker("dos", entity_id).await? {
            let body = self.children(entity_id).await?;
            if body.is_empty() {
                return Err(malformed());
            }
            return Ok(Node::Do(body));
        }

        for (table, mutable) in [("locals", false), ("fennel_vars", true)] {
            if self.has_marker(table, entity_id).await? {
                let [value] = self
                    .children(entity_id)
                    .await?
                    .try_into()
                    .map_err(|_| malformed())?;
                let [name] = self
                    .bindings(entity_id)
                    .await?
                    .try_into()
                    .map_err(|_| malformed())?;
                return Ok(if mutable {
                    Node::FennelVar { name, value }
                } else {
                    Node::Local { name, value }
                });
            }
        }

        if self.has_marker("sets", entity_id).await? {
            let [target, value] = self
                .children(entity_id)
                .await?
                .try_into()
                .map_err(|_| malformed())?;
            return Ok(Node::Set { target, value });
        }

        if self.has_marker("eachs", entity_id).await? {
            let mut children = self.children(entity_id).await?;
            let names = self.bindings(entity_id).await?;
            if names.is_empty() || children.len() < 2 {
                return Err(malformed());
            }
            let body = children.split_off(1);
            return Ok(Node::Each {
                names,
                iterator: children[0],
                body,
            });
        }

        if self.has_marker("fors", entity_id).await? {
            let mut children = self.children(entity_id).await?;
            let [name] = self
                .bindings(entity_id)
                .await?
                .try_into()
                .map_err(|_| malformed())?;
            if children.len() < 4 {
                return Err(malformed());
            }
            let body = children.split_off(3);
            return Ok(Node::For {
                name,
                start: children[0],
                stop: children[1],
                step: children[2],
                body,
            });
        }

        if self.has_marker("kv_tables", entity_id).await? {
            let values = self.children(entity_id).await?;
            let keys = self.strings(entity_id).await?;
            if keys.len() != values.len() {
                return Err(malformed());
            }
            return Ok(Node::Table(keys.into_iter().zip(values).collect()));
        }

        if self.has_marker("dots", entity_id).await? {
            let mut keys = self.children(entity_id).await?;
            if keys.len() < 2 {
                return Err(malformed());
            }
            let table = keys.remove(0);
            return Ok(Node::Dot { table, keys });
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

    /// The node's ordered strings from the `names` table, unparsed.
    async fn strings(&self, entity_id: i64) -> Result<Vec<String>> {
        Ok(
            sqlx::query_scalar("SELECT name FROM names WHERE entity_id = ? ORDER BY position")
                .bind(entity_id)
                .fetch_all(&self.pool)
                .await?,
        )
    }

    async fn names(&self, entity_id: i64) -> Result<Vec<Name>> {
        self.strings(entity_id)
            .await?
            .iter()
            .map(|s| s.parse().map_err(Error::from))
            .collect()
    }

    /// The names a Fennel form binds.
    async fn bindings(&self, entity_id: i64) -> Result<Vec<Symbol>> {
        self.strings(entity_id)
            .await?
            .iter()
            .map(|s| Symbol::binding(s).map_err(Error::from))
            .collect()
    }
}
