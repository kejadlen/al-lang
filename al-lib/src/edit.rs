//! Change stored trees in place, and find what to change.
//!
//! Every edit changes one node and keeps its entity ID, so the root of a
//! program keeps its ID through any number of edits and `al export ROOT`
//! prints the edited program. A node with several parents changes under all
//! of them; [`Database::parents`] lists them. Positions are 1-based, like
//! `:children` indexes in the export.
//!
//! The edits are the smallest set that covers every change to a tree:
//!
//! - Structure: [`set_child`](Database::set_child) and
//!   [`replace`](Database::replace) put any node, new or existing, where
//!   another was; [`insert_child`](Database::insert_child) and
//!   [`remove_child`](Database::remove_child) grow and shrink the kinds whose
//!   child count varies: list elements, call arguments, `if` branches,
//!   let bindings, table entries, `.` keys, operator operands, and the
//!   bodies of `fennel-fn`, `fennel-let`, `do`, `each`, and `for`.
//! - Fields: [`set_value`](Database::set_value),
//!   [`set_name`](Database::set_name), [`set_op`](Database::set_op),
//!   [`set_params`](Database::set_params), and
//!   [`set_names`](Database::set_names).
//!
//! Changing a node's kind is a `replace` with a node built by `insert-*` or
//! `import`. Every edit checks that the result is still a well-formed tree:
//! child counts fit the kind, names are valid and distinct, a `set` assigns
//! to a `sym` or `.`, and no node ends up inside its own subtree.

use sqlx::SqliteConnection;

use crate::db::{self, Database, Operator};
use crate::name::Name;
use crate::node::Node;
use crate::operator::FennelOp;
use crate::strings::StringOp;
use crate::symbol::Symbol;

#[derive(Debug, thiserror::Error)]
pub enum Error {
    #[error(transparent)]
    Db(#[from] db::Error),
    #[error(
        "entity {id} is {} `{kind}` node; {command} works on {expected}",
        article(kind)
    )]
    WrongKind {
        id: i64,
        kind: &'static str,
        command: &'static str,
        expected: &'static str,
    },
    #[error(
        "entity {id} ({} `{kind}` node) has no position {position} for {command}: {allowed}",
        article(kind)
    )]
    BadPosition {
        id: i64,
        kind: &'static str,
        position: usize,
        command: &'static str,
        allowed: String,
    },
    #[error(
        "can't put entity {child} under entity {parent}: {parent} is inside {child}'s subtree, so the tree would contain itself"
    )]
    Cycle { parent: i64, child: i64 },
    #[error("entity {0} has no parent; it is a root, so use the other entity's ID in its place")]
    NoParent(i64),
    #[error(
        "invalid value {value:?} for {} `{kind}` node: expected {expected}",
        article(kind)
    )]
    InvalidValue {
        value: String,
        kind: &'static str,
        expected: &'static str,
    },
    #[error(
        "entity {id} has {expected} {what}, but {actual} names were given; to add or remove one, use insert-child or remove-child"
    )]
    NameCount {
        id: i64,
        what: &'static str,
        expected: usize,
        actual: usize,
    },
    #[error("{0}")]
    Usage(String),
}

pub type Result<T> = std::result::Result<T, Error>;

/// `a` or `an`, for a kind name in a message.
fn article(kind: &str) -> &'static str {
    if kind.starts_with(['a', 'e', 'i', 'o', 'u']) {
        "an"
    } else {
        "a"
    }
}

/// The kinds `insert-child` and `remove-child` work on, for messages.
const VARIADIC_KINDS: &str = "list, call, if, let, fennel-fn, fennel-let, do, each, for, table, and `.` nodes and Fennel operators (other kinds have a fixed number of children)";

/// What the names of a run of children are, when they have names.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
enum Labels {
    /// Al's names, for an original `let`.
    Names,
    /// Symbols that a Fennel form binds, for a `fennel-let`.
    Bindings,
    /// Any strings, for a table's keys.
    Keys,
}

/// A run of children that `insert-child` and `remove-child` can grow and
/// shrink.
#[derive(Debug, Clone, Copy)]
struct Run {
    /// The 1-based position of its first child.
    start: usize,
    len: usize,
    min: usize,
    max: Option<usize>,
    /// What its children are, for messages: "body expressions".
    what: &'static str,
    /// Names, one per child, held in the `names` table in the same order.
    /// A named run always starts at position 1.
    labels: Option<Labels>,
}

impl Run {
    fn new(start: usize, len: usize, min: usize, what: &'static str) -> Self {
        Self {
            start,
            len,
            min,
            max: None,
            what,
            labels: None,
        }
    }

    fn named(len: usize, min: usize, what: &'static str, labels: Labels) -> Self {
        Self {
            labels: Some(labels),
            ..Self::new(1, len, min, what)
        }
    }
}

/// The runs of `node`'s children whose length can change.
fn runs(node: &Node) -> Vec<Run> {
    let len = node.children().len();
    match node {
        Node::List(_) => vec![Run::new(1, len, 0, "elements")],
        Node::Call { .. } => vec![Run::new(2, len - 1, 0, "arguments")],
        Node::If(_) => vec![Run::new(1, len, 2, "children")],
        Node::Let { bindings, .. } => {
            vec![Run::named(bindings.len(), 1, "bindings", Labels::Names)]
        }
        Node::FennelLet { bindings, body } => vec![
            Run::named(bindings.len(), 1, "bindings", Labels::Bindings),
            Run::new(bindings.len() + 1, body.len(), 1, "body expressions"),
        ],
        Node::FennelFn { .. } | Node::Do(_) => vec![Run::new(1, len, 1, "body expressions")],
        Node::Each { .. } => vec![Run::new(2, len - 1, 1, "body expressions")],
        Node::For { .. } => vec![Run::new(4, len - 3, 1, "body expressions")],
        Node::Table(_) => vec![Run::named(len, 0, "entries", Labels::Keys)],
        Node::Dot { .. } => vec![Run::new(2, len - 1, 1, "keys")],
        Node::FennelOp { op, .. } => vec![Run {
            max: op.arity().max,
            ..Run::new(1, len, op.arity().min, "operands")
        }],
        _ => Vec::new(),
    }
}

/// The node's names, in order, as stored for a named run.
fn labels_of(node: &Node) -> Vec<String> {
    match node {
        Node::Let { bindings, .. } => bindings.iter().map(|(n, _)| n.to_string()).collect(),
        Node::FennelLet { bindings, .. } => bindings.iter().map(|(n, _)| n.to_string()).collect(),
        Node::Table(entries) => entries.iter().map(|(k, _)| k.clone()).collect(),
        _ => Vec::new(),
    }
}

/// Checks a new name for a named run, and that it differs from the rest.
fn check_label(labels: Labels, name: &str, others: &[String]) -> Result<String> {
    let name = match labels {
        Labels::Names => name.parse::<Name>().map_err(db::Error::from)?.to_string(),
        Labels::Bindings => Symbol::binding(name).map_err(db::Error::from)?.to_string(),
        Labels::Keys => name.to_string(),
    };
    if others.contains(&name) {
        return Err(match labels {
            Labels::Keys => db::Error::DuplicateKey(crate::strings::fennel_string(&name)),
            _ => db::Error::DuplicateName(name),
        }
        .into());
    }
    Ok(name)
}

fn distinct(names: &[&str]) -> Result<Vec<Name>> {
    let mut out: Vec<Name> = Vec::with_capacity(names.len());
    for s in names {
        let name: Name = s.parse().map_err(db::Error::from)?;
        if out.contains(&name) {
            return Err(db::Error::DuplicateName(name.to_string()).into());
        }
        out.push(name);
    }
    Ok(out)
}

impl Database {
    /// Every place `id` is a child, as (parent, 1-based position), ordered
    /// by parent then position.
    pub async fn parents(&self, id: i64) -> Result<Vec<(i64, usize)>> {
        self.node(id).await?;
        let rows: Vec<(i64, i64)> = sqlx::query_as(
            "SELECT parent_id, position FROM children WHERE child_id = ? ORDER BY parent_id, position",
        )
        .bind(id)
        .fetch_all(&self.pool)
        .await
        .map_err(db::Error::from)?;
        Ok(rows
            .into_iter()
            .map(|(parent, position)| (parent, position as usize + 1))
            .collect())
    }

    /// Makes `child` the child of `parent` at `position`, in place of the
    /// child there now. Any position the kind has can change, including a
    /// call's callee and a let's body. A `set`'s target must stay a `sym`
    /// or a `.` node.
    pub async fn set_child(&self, parent: i64, position: usize, child: i64) -> Result<()> {
        let node = self.node(parent).await?;
        let mut children = node.children();
        if position == 0 || position > children.len() {
            return Err(Error::BadPosition {
                id: parent,
                kind: node.kind_name(),
                position,
                command: "set-child",
                allowed: match children.len() {
                    0 => "it has no children".to_string(),
                    n => format!("its children are at positions 1 to {n}"),
                },
            });
        }
        self.check_can_hold(parent, child).await?;
        if matches!(node, Node::Set { .. }) && position == 1 {
            self.check_set_target(child).await?;
        }
        children[position - 1] = child;
        self.rewrite(parent, Some(&children), None::<&[String]>)
            .await
    }

    /// Puts `new` everywhere `old` is a child, and returns how many places
    /// changed. `old` itself is unchanged and no longer in those trees.
    pub async fn replace(&self, old: i64, new: i64) -> Result<usize> {
        let places = self.parents(old).await?;
        if places.is_empty() {
            return Err(Error::NoParent(old));
        }
        for &(parent, position) in &places {
            self.check_can_hold(parent, new).await?;
            if position == 1 && matches!(self.node(parent).await?, Node::Set { .. }) {
                self.check_set_target(new).await?;
            }
        }
        let mut tx = self.pool.begin().await.map_err(db::Error::from)?;
        for &(parent, position) in &places {
            sqlx::query("UPDATE children SET child_id = ? WHERE parent_id = ? AND position = ?")
                .bind(new)
                .bind(parent)
                .bind(position as i64 - 1)
                .execute(&mut *tx)
                .await
                .map_err(db::Error::from)?;
        }
        tx.commit().await.map_err(db::Error::from)?;
        Ok(places.len())
    }

    /// Inserts `child` at `position` among `parent`'s children, moving the
    /// child there and those after it one position later.
    ///
    /// A list takes an element at 1 to its length + 1, and a call takes an
    /// argument at 2 (just after the callee) to its length + 1. A body
    /// takes an expression anywhere from its first position to just past
    /// its last. A let or a table takes a new binding or entry, named by
    /// `name`, at 1 to its count + 1, the last being just after the others.
    /// `name` is required for those and refused elsewhere; a `fennel-let`
    /// takes a binding with `name` and a body expression without.
    pub async fn insert_child(
        &self,
        parent: i64,
        position: usize,
        child: i64,
        name: Option<&str>,
    ) -> Result<()> {
        let node = self.node(parent).await?;
        let kind = node.kind_name();
        let runs = runs(&node);
        if runs.is_empty() {
            return Err(Error::WrongKind {
                id: parent,
                kind,
                command: "insert-child",
                expected: VARIADIC_KINDS,
            });
        }
        let candidates: Vec<&Run> = runs
            .iter()
            .filter(|run| run.labels.is_some() == name.is_some())
            .collect();
        if candidates.is_empty() {
            return Err(Error::Usage(match name {
                Some(_) => format!(
                    "entity {parent} is {} `{kind}` node, whose children have no names; drop --name",
                    article(kind)
                ),
                None => format!(
                    "entity {parent} is {} `{kind}` node, so the new {} needs a name (--name)",
                    article(kind),
                    if kind == "table" { "entry" } else { "binding" }
                ),
            }));
        }
        let Some(run) = candidates
            .iter()
            .find(|run| position >= run.start && position <= run.start + run.len)
        else {
            let allowed: Vec<String> = candidates
                .iter()
                .map(|run| format!("use {} to {}", run.start, run.start + run.len))
                .collect();
            return Err(Error::BadPosition {
                id: parent,
                kind,
                position,
                command: "insert-child",
                allowed: allowed.join(", or "),
            });
        };
        if run.max.is_some_and(|max| run.len >= max) {
            return Err(Error::Usage(format!(
                "entity {parent} (`{kind}`) takes at most {} {}, and it has them all",
                run.max.unwrap_or_default(),
                run.what
            )));
        }
        let mut names = None;
        if let (Some(labels), Some(name)) = (run.labels, name) {
            let mut current = labels_of(&node);
            let name = check_label(labels, name, &current)?;
            current.insert(position - 1, name);
            names = Some(current);
        }
        self.check_can_hold(parent, child).await?;
        let mut children = node.children();
        children.insert(position - 1, child);
        self.rewrite(parent, Some(&children), names.as_deref())
            .await
    }

    /// Removes the child at `position`, moving those after it one position
    /// earlier: a list element, a call argument (not the callee), an `if`
    /// child, a let binding or table entry (its name and value), a body
    /// expression, a `.` key, or an operand. A kind's minimum stays: a let
    /// keeps one binding, a body one expression, and an `if` two children.
    pub async fn remove_child(&self, parent: i64, position: usize) -> Result<()> {
        let node = self.node(parent).await?;
        let kind = node.kind_name();
        let runs = runs(&node);
        if runs.is_empty() {
            return Err(Error::WrongKind {
                id: parent,
                kind,
                command: "remove-child",
                expected: VARIADIC_KINDS,
            });
        }
        let Some(run) = runs
            .iter()
            .find(|run| position >= run.start && position < run.start + run.len)
        else {
            let allowed: Vec<String> = runs
                .iter()
                .filter(|run| run.len > 0)
                .map(|run| format!("use {} to {}", run.start, run.start + run.len - 1))
                .collect();
            return Err(Error::BadPosition {
                id: parent,
                kind,
                position,
                command: "remove-child",
                allowed: if allowed.is_empty() {
                    "it has nothing to remove".to_string()
                } else {
                    allowed.join(", or ")
                },
            });
        };
        if run.len <= run.min {
            let instead = match &node {
                Node::Let { .. } | Node::FennelLet { .. } if run.labels.is_some() => {
                    "; replace the let with its body instead"
                }
                _ => "; replace the node instead",
            };
            return Err(Error::Usage(format!(
                "entity {parent} has {} {}, and {} `{kind}` node needs at least {}{instead}",
                run.len,
                run.what,
                article(kind),
                run.min
            )));
        }
        let mut children = node.children();
        children.remove(position - 1);
        let mut names = None;
        if run.labels.is_some() {
            let mut current = labels_of(&node);
            current.remove(position - 1);
            names = Some(current);
        }
        self.rewrite(parent, Some(&children), names.as_deref())
            .await
    }

    /// Sets the value of an `int`, `bool`, or `str` node from its text: a
    /// decimal integer, `true` or `false`, or any string.
    pub async fn set_value(&self, id: i64, value: &str) -> Result<()> {
        let node = self.node(id).await?;
        let invalid = |kind, expected| Error::InvalidValue {
            value: value.to_string(),
            kind,
            expected,
        };
        let query = match node {
            Node::Int(_) => {
                let v: i64 = value
                    .parse()
                    .map_err(|_| invalid("int", "a 64-bit integer such as 5 or -7"))?;
                sqlx::query("UPDATE literals SET value = ? WHERE entity_id = ?").bind(v)
            }
            Node::Bool(_) => {
                let v: bool = value
                    .parse()
                    .map_err(|_| invalid("bool", "true or false"))?;
                sqlx::query("UPDATE booleans SET value = ? WHERE entity_id = ?").bind(v as i64)
            }
            Node::Str(_) => {
                sqlx::query("UPDATE strings SET value = ? WHERE entity_id = ?").bind(value)
            }
            other => {
                return Err(Error::WrongKind {
                    id,
                    kind: other.kind_name(),
                    command: "set-value",
                    expected: "int, bool, and str nodes",
                });
            }
        };
        query
            .bind(id)
            .execute(&self.pool)
            .await
            .map_err(db::Error::from)?;
        Ok(())
    }

    /// Renames a `var` or `sym` node, changes the key a `field` node reads,
    /// renames what a `local`, `fennel-var`, or `for` binds, or names a
    /// `fennel-fn`.
    pub async fn set_name(&self, id: i64, name: &str) -> Result<()> {
        let node = self.node(id).await?;
        let name: String = match node {
            Node::Var(_) | Node::Field { .. } => {
                name.parse::<Name>().map_err(db::Error::from)?.to_string()
            }
            Node::Sym(_) => Symbol::reference(name)
                .map_err(db::Error::from)?
                .to_string(),
            Node::Local { .. } | Node::FennelVar { .. } | Node::For { .. } => {
                Symbol::binding(name).map_err(db::Error::from)?.to_string()
            }
            Node::FennelFn { .. } => {
                let name = Symbol::binding(name).map_err(db::Error::from)?;
                return self.set_fn_name(id, Some(&name)).await;
            }
            _ => {
                return Err(Error::WrongKind {
                    id,
                    kind: node.kind_name(),
                    command: "set-name",
                    expected: "var, field, sym, local, fennel-var, for, and fennel-fn nodes (use set-params for parameters and set-names for let, each, and table)",
                });
            }
        };
        self.rewrite(id, None, Some(&[name])).await
    }

    /// Makes a `fennel-fn` anonymous.
    pub async fn clear_name(&self, id: i64) -> Result<()> {
        let node = self.node(id).await?;
        let Node::FennelFn { .. } = node else {
            return Err(Error::WrongKind {
                id,
                kind: node.kind_name(),
                command: "set-name with no name",
                expected: "fennel-fn nodes, to make them anonymous",
            });
        };
        self.set_fn_name(id, None).await
    }

    async fn set_fn_name(&self, id: i64, name: Option<&Symbol>) -> Result<()> {
        sqlx::query("UPDATE fennel_fns SET name = ? WHERE entity_id = ?")
            .bind(name.map(Symbol::as_str))
            .bind(id)
            .execute(&self.pool)
            .await
            .map_err(db::Error::from)?;
        Ok(())
    }

    /// Changes the operator of an `op` node, of a Fennel operator to one
    /// that takes as many operands, or of a `strop` node to one with the
    /// same number of operands.
    pub async fn set_op(&self, id: i64, op: &str) -> Result<()> {
        let node = self.node(id).await?;
        let query = match node {
            Node::Op { .. } => {
                let parsed: Operator = op
                    .parse()
                    .map_err(|_| db::Error::InvalidOperator(op.to_string()))?;
                sqlx::query("UPDATE operations SET operator = ? WHERE entity_id = ?")
                    .bind(parsed.to_string())
            }
            Node::FennelOp {
                op: current,
                operands,
            } => {
                if op == "length" {
                    return Err(Error::Usage(format!(
                        "length is a node kind of its own, so `{current}` can't become it in place; build it with insert-length and replace entity {id} with it"
                    )));
                }
                let parsed: FennelOp = op
                    .parse()
                    .map_err(|_| db::Error::InvalidFennelOp(op.to_string()))?;
                if !parsed.arity().allows(operands.len()) {
                    return Err(Error::Usage(format!(
                        "can't change `{current}` ({} operands) to `{parsed}` in place: `{parsed}` takes {}; add or remove operands first, or build the new operation and replace entity {id} with it",
                        operands.len(),
                        parsed.arity()
                    )));
                }
                sqlx::query("UPDATE fennel_operators SET operator = ? WHERE entity_id = ?")
                    .bind(parsed.as_str())
            }
            Node::StrOp {
                op: current,
                operands,
            } => {
                let parsed: StringOp = op
                    .parse()
                    .map_err(|_| db::Error::InvalidStringOp(op.to_string()))?;
                if parsed.arity() != operands.len() {
                    return Err(Error::Usage(format!(
                        "can't change `{current}` ({} operands) to `{parsed}` ({} operands) in place; build the new operation and replace entity {id} with it",
                        operands.len(),
                        parsed.arity()
                    )));
                }
                sqlx::query("UPDATE string_ops SET op = ? WHERE entity_id = ?")
                    .bind(parsed.as_str())
            }
            other => {
                return Err(Error::WrongKind {
                    id,
                    kind: other.kind_name(),
                    command: "set-op",
                    expected: "op, strop, and Fennel operator nodes",
                });
            }
        };
        query
            .bind(id)
            .execute(&self.pool)
            .await
            .map_err(db::Error::from)?;
        Ok(())
    }

    /// Replaces a `fn` or `fennel-fn` node's parameters. The body is
    /// unchanged, so variables in it that named a removed parameter now
    /// refer to whatever encloses the function.
    pub async fn set_params(&self, id: i64, params: &[&str]) -> Result<()> {
        let node = self.node(id).await?;
        let params: Vec<String> = match node {
            Node::Fn { .. } => distinct(params)?.iter().map(Name::to_string).collect(),
            Node::FennelFn { .. } => db::distinct_bindings(params)?
                .iter()
                .map(Symbol::to_string)
                .collect(),
            _ => {
                return Err(Error::WrongKind {
                    id,
                    kind: node.kind_name(),
                    command: "set-params",
                    expected: "fn and fennel-fn nodes",
                });
            }
        };
        self.rewrite(id, None, Some(&params)).await
    }

    /// Renames the bindings of a `let` or `fennel-let` node or the keys of
    /// a table, one per child in order, or sets the names an `each` binds
    /// (any number, at least one). References to the old names are
    /// unchanged.
    pub async fn set_names(&self, id: i64, names: &[&str]) -> Result<()> {
        let node = self.node(id).await?;
        let (labels, count, what) = match &node {
            Node::Let { bindings, .. } => (Labels::Names, Some(bindings.len()), "bindings"),
            Node::FennelLet { bindings, .. } => {
                (Labels::Bindings, Some(bindings.len()), "bindings")
            }
            Node::Table(entries) => (Labels::Keys, Some(entries.len()), "entries"),
            Node::Each { .. } => {
                if names.is_empty() {
                    return Err(db::Error::EmptyEach.into());
                }
                (Labels::Bindings, None, "names")
            }
            _ => {
                return Err(Error::WrongKind {
                    id,
                    kind: node.kind_name(),
                    command: "set-names",
                    expected: "let, fennel-let, each, and table nodes",
                });
            }
        };
        if let Some(expected) = count
            && names.len() != expected
        {
            return Err(Error::NameCount {
                id,
                what,
                expected,
                actual: names.len(),
            });
        }
        let mut out: Vec<String> = Vec::with_capacity(names.len());
        for name in names {
            let name = check_label(labels, name, &out)?;
            out.push(name);
        }
        self.rewrite(id, None, Some(&out)).await
    }

    /// Fails unless `child` is a node that can go under `parent` without
    /// making `parent` part of its own subtree.
    async fn check_can_hold(&self, parent: i64, child: i64) -> Result<()> {
        self.node(child).await?;
        let found: Option<i64> = sqlx::query_scalar(
            "WITH RECURSIVE subtree(id) AS (
                 SELECT ?
                 UNION
                 SELECT child_id FROM children JOIN subtree ON parent_id = subtree.id
             )
             SELECT id FROM subtree WHERE id = ?",
        )
        .bind(child)
        .bind(parent)
        .fetch_optional(&self.pool)
        .await
        .map_err(db::Error::from)?;
        match found {
            Some(_) => Err(Error::Cycle { parent, child }),
            None => Ok(()),
        }
    }

    /// Replaces `id`'s children, names, or both, in one transaction.
    async fn rewrite<S: AsRef<str>>(
        &self,
        id: i64,
        children: Option<&[i64]>,
        names: Option<&[S]>,
    ) -> Result<()> {
        let mut tx = self.pool.begin().await.map_err(db::Error::from)?;
        rewrite_rows(&mut tx, id, children, names)
            .await
            .map_err(db::Error::from)?;
        tx.commit().await.map_err(db::Error::from)?;
        Ok(())
    }
}

async fn rewrite_rows<S: AsRef<str>>(
    conn: &mut SqliteConnection,
    id: i64,
    children: Option<&[i64]>,
    names: Option<&[S]>,
) -> std::result::Result<(), sqlx::Error> {
    // Delete and reinsert rather than shift positions, which would collide
    // with UNIQUE(parent_id, position) partway through an UPDATE.
    if let Some(children) = children {
        sqlx::query("DELETE FROM children WHERE parent_id = ?")
            .bind(id)
            .execute(&mut *conn)
            .await?;
        for (position, child) in children.iter().enumerate() {
            sqlx::query("INSERT INTO children (parent_id, child_id, position) VALUES (?, ?, ?)")
                .bind(id)
                .bind(child)
                .bind(position as i64)
                .execute(&mut *conn)
                .await?;
        }
    }
    if let Some(names) = names {
        sqlx::query("DELETE FROM names WHERE entity_id = ?")
            .bind(id)
            .execute(&mut *conn)
            .await?;
        for (position, name) in names.iter().enumerate() {
            sqlx::query("INSERT INTO names (entity_id, position, name) VALUES (?, ?, ?)")
                .bind(id)
                .bind(position as i64)
                .bind(name.as_ref())
                .execute(&mut *conn)
                .await?;
        }
    }
    Ok(())
}

#[cfg(test)]
mod tests {
    use super::*;

    /// A tree with a list, a call, a let, and every leaf kind:
    /// `(let [f (fn [x] (+ x 1)) s "a"] (f [1 true] (. s :key) (.. s s)))`.
    const TREE: &str = r#"{:kind :let :names ["f" "s"]
 :children [{:kind :fn :params ["x"]
             :children [{:kind :op :op "+"
                         :children [{:kind :var :name "x"}
                                    {:kind :int :value 1}]}]}
            {:kind :str :value "a"}
            {:kind :call
             :children [{:kind :var :name "f"}
                        {:kind :list
                         :children [{:kind :int :value 1}
                                    {:kind :bool :value true}]}
                        {:kind :field :name "key"
                         :children [{:kind :var :name "s"}]}
                        {:kind :strop :op ".."
                         :children [{:kind :var :name "s"}
                                    {:kind :var :name "s"}]}]}]}"#;

    // Entity IDs in TREE, as import numbers them (children first).
    const X: i64 = 1;
    const ONE: i64 = 2;
    const PLUS: i64 = 3;
    const FN: i64 = 4;
    const STR: i64 = 5;
    const BOOL: i64 = 8;
    const LIST: i64 = 9;
    const FIELD: i64 = 11;
    const STROP: i64 = 14;
    const CALL: i64 = 15;
    const LET: i64 = 16;

    async fn setup() -> Database {
        let db = Database::open_in_memory().await.unwrap();
        assert_eq!(db.import(TREE).await.unwrap(), LET);
        db
    }

    /// Asserts that the tree at `id` exports the same as `expected`, an
    /// export literal in any layout.
    async fn assert_tree(db: &Database, id: i64, expected: &str) {
        let scratch = Database::open_in_memory().await.unwrap();
        let want = scratch.import(expected).await.unwrap();
        assert_eq!(
            db.export(id).await.unwrap(),
            scratch.export(want).await.unwrap()
        );
    }

    fn int(v: i64) -> String {
        format!("{{:kind :int :value {v}}}")
    }

    #[tokio::test]
    async fn parents_lists_every_place_a_node_is_used() -> Result<()> {
        let db = setup().await;
        assert_eq!(db.parents(ONE).await?, [(PLUS, 2)]);
        assert_eq!(db.parents(LET).await?, []);
        let shared = db.insert_list(&[ONE, ONE]).await?;
        assert_eq!(
            db.parents(ONE).await?,
            [(PLUS, 2), (shared, 1), (shared, 2)]
        );
        assert!(matches!(
            db.parents(99).await,
            Err(Error::Db(db::Error::EntityNotFound(99)))
        ));
        Ok(())
    }

    #[tokio::test]
    async fn set_child_puts_a_node_at_any_position() -> Result<()> {
        let db = setup().await;
        let five = db.insert_literal(5).await?;
        db.set_child(PLUS, 2, five).await?;
        assert_tree(
            &db,
            PLUS,
            &format!(
                r#"{{:kind :op :op "+" :children [{{:kind :var :name "x"}} {}]}}"#,
                int(5)
            ),
        )
        .await;
        // The replaced node is untouched and no longer used here.
        assert_eq!(db.parents(ONE).await?, []);

        // A call's callee and a let's body are positions too.
        let g = db.insert_variable("g").await?;
        db.set_child(CALL, 1, g).await?;
        assert_eq!(db.parents(g).await?, [(CALL, 1)]);
        db.set_child(LET, 3, STR).await?;
        assert_tree(
            &db,
            LET,
            r#"{:kind :let :names ["f" "s"]
                :children [{:kind :fn :params ["x"]
                            :children [{:kind :op :op "+"
                                        :children [{:kind :var :name "x"} {:kind :int :value 5}]}]}
                           {:kind :str :value "a"}
                           {:kind :str :value "a"}]}"#,
        )
        .await;
        Ok(())
    }

    #[tokio::test]
    async fn set_child_rejects_bad_positions_children_and_cycles() -> Result<()> {
        let db = setup().await;
        for (parent, position, allowed) in [
            (PLUS, 0, "positions 1 to 2"),
            (PLUS, 3, "positions 1 to 2"),
            (LET, 4, "positions 1 to 3"),
            (ONE, 1, "it has no children"),
        ] {
            let err = db.set_child(parent, position, STR).await.unwrap_err();
            assert!(matches!(err, Error::BadPosition { .. }), "{err}");
            assert!(err.to_string().contains(allowed), "{err}");
        }
        assert!(matches!(
            db.set_child(PLUS, 1, 99).await,
            Err(Error::Db(db::Error::EntityNotFound(99)))
        ));
        assert!(matches!(
            db.set_child(PLUS, 1, PLUS).await,
            Err(Error::Cycle {
                parent: PLUS,
                child: PLUS
            })
        ));
        // FN contains PLUS, so FN can't go under PLUS.
        let err = db.set_child(PLUS, 1, FN).await.unwrap_err();
        assert!(matches!(
            err,
            Error::Cycle {
                parent: PLUS,
                child: FN
            }
        ));
        assert_eq!(
            err.to_string(),
            "can't put entity 4 under entity 3: 3 is inside 4's subtree, so the tree would contain itself"
        );
        assert_tree(&db, LET, TREE).await;
        Ok(())
    }

    #[tokio::test]
    async fn replace_swaps_every_use() -> Result<()> {
        let db = setup().await;
        let t = db.insert_variable("t").await?;
        // `s` is used three times, as separate nodes; share one first.
        db.set_child(STROP, 1, 13).await?;
        assert_eq!(db.replace(13, t).await?, 2);
        assert_tree(
            &db,
            STROP,
            r#"{:kind :strop :op ".." :children [{:kind :var :name "t"} {:kind :var :name "t"}]}"#,
        )
        .await;
        assert!(matches!(
            db.replace(LET, t).await,
            Err(Error::NoParent(LET))
        ));
        assert!(matches!(db.replace(X, FN).await, Err(Error::Cycle { .. })));
        assert_eq!(db.parents(X).await?, [(PLUS, 1)]);
        Ok(())
    }

    #[tokio::test]
    async fn insert_child_grows_lists_calls_and_lets() -> Result<()> {
        let db = setup().await;
        let zero = db.insert_literal(0).await?;
        let nine = db.insert_literal(9).await?;
        db.insert_child(LIST, 1, zero, None).await?;
        db.insert_child(LIST, 4, nine, None).await?;
        assert_tree(
            &db,
            LIST,
            &format!(
                "{{:kind :list :children [{} {} {{:kind :bool :value true}} {}]}}",
                int(0),
                int(1),
                int(9)
            ),
        )
        .await;

        let arg = db.insert_literal(7).await?;
        db.insert_child(CALL, 2, arg, None).await?;
        assert_eq!(db.parents(arg).await?, [(CALL, 2)]);
        assert_eq!(db.parents(LIST).await?, [(CALL, 3)]);

        // A let binding goes before the body, with its name in step.
        let g = db.insert_literal(3).await?;
        db.insert_child(LET, 3, g, Some("g")).await?;
        let h = db.insert_literal(4).await?;
        db.insert_child(LET, 1, h, Some("h")).await?;
        let Node::Let { bindings, body } = db.node(LET).await? else {
            panic!("still a let")
        };
        let names: Vec<&str> = bindings.iter().map(|(n, _)| n.as_str()).collect();
        assert_eq!(names, ["h", "f", "s", "g"]);
        let values: Vec<i64> = bindings.iter().map(|(_, v)| *v).collect();
        assert_eq!(values, [h, FN, STR, g]);
        assert_eq!(body, CALL);
        Ok(())
    }

    #[tokio::test]
    async fn insert_child_rejects_what_would_not_fit() -> Result<()> {
        let db = setup().await;
        let n = db.insert_literal(0).await?;
        let position = |r: Result<()>| match r {
            Err(err @ Error::BadPosition { .. }) => err.to_string(),
            other => panic!("{other:?}"),
        };
        assert!(position(db.insert_child(LIST, 0, n, None).await).contains("use 1 to 3"));
        assert!(position(db.insert_child(LIST, 4, n, None).await).contains("use 1 to 3"));
        // Position 1 is the callee, which insert-child doesn't change.
        assert!(position(db.insert_child(CALL, 1, n, None).await).contains("use 2 to 5"));
        assert!(position(db.insert_child(LET, 4, n, Some("g")).await).contains("use 1 to 3"));
        assert!(matches!(
            db.insert_child(PLUS, 1, n, None).await,
            Err(Error::WrongKind { kind: "op", .. })
        ));
        assert!(matches!(
            db.insert_child(LET, 1, n, None).await,
            Err(Error::Usage(_))
        ));
        assert!(matches!(
            db.insert_child(LIST, 1, n, Some("a")).await,
            Err(Error::Usage(_))
        ));
        assert!(matches!(
            db.insert_child(LET, 1, n, Some("s")).await,
            Err(Error::Db(db::Error::DuplicateName(_)))
        ));
        assert!(matches!(
            db.insert_child(LET, 1, n, Some("Bad")).await,
            Err(Error::Db(db::Error::InvalidName(_)))
        ));
        assert!(matches!(
            db.insert_child(LIST, 1, CALL, None).await,
            Err(Error::Cycle { .. })
        ));
        assert_tree(&db, LET, TREE).await;
        Ok(())
    }

    #[tokio::test]
    async fn remove_child_shrinks_lists_calls_and_lets() -> Result<()> {
        let db = setup().await;
        db.remove_child(LIST, 1).await?;
        assert_tree(
            &db,
            LIST,
            "{:kind :list :children [{:kind :bool :value true}]}",
        )
        .await;
        db.remove_child(LIST, 1).await?;
        assert_tree(&db, LIST, "{:kind :list :children []}").await;
        assert!(
            db.remove_child(LIST, 1)
                .await
                .unwrap_err()
                .to_string()
                .contains("it has nothing to remove")
        );

        db.remove_child(CALL, 4).await?;
        assert_eq!(db.parents(FIELD).await?, [(CALL, 3)]);
        assert_eq!(db.parents(STROP).await?, []);
        assert!(matches!(
            db.remove_child(CALL, 1).await,
            Err(Error::BadPosition { .. })
        ));

        db.remove_child(LET, 1).await?;
        let Node::Let { bindings, body } = db.node(LET).await? else {
            panic!("still a let")
        };
        assert_eq!(bindings.len(), 1);
        assert_eq!(
            (bindings[0].0.as_str(), bindings[0].1, body),
            ("s", STR, CALL)
        );
        // The body (now position 2) and the last binding stay.
        assert!(matches!(
            db.remove_child(LET, 1).await,
            Err(Error::Usage(_))
        ));
        assert!(matches!(
            db.remove_child(FN, 1).await,
            Err(Error::WrongKind { kind: "fn", .. })
        ));
        Ok(())
    }

    #[tokio::test]
    async fn set_value_changes_ints_bools_and_strings() -> Result<()> {
        let db = setup().await;
        db.set_value(ONE, "-42").await?;
        db.set_value(BOOL, "false").await?;
        db.set_value(STR, "say \"hi\"\n").await?;
        assert!(matches!(db.node(ONE).await?, Node::Int(-42)));
        assert!(matches!(db.node(BOOL).await?, Node::Bool(false)));
        assert_eq!(db.node(STR).await?, Node::Str("say \"hi\"\n".to_string()));

        let err = db.set_value(ONE, "1.5").await.unwrap_err();
        assert_eq!(
            err.to_string(),
            "invalid value \"1.5\" for an `int` node: expected a 64-bit integer such as 5 or -7"
        );
        assert!(matches!(
            db.set_value(BOOL, "yes").await,
            Err(Error::InvalidValue { .. })
        ));
        let err = db.set_value(X, "1").await.unwrap_err();
        assert_eq!(
            err.to_string(),
            "entity 1 is a `var` node; set-value works on int, bool, and str nodes"
        );
        Ok(())
    }

    #[tokio::test]
    async fn set_name_renames_vars_and_fields() -> Result<()> {
        let db = setup().await;
        db.set_name(X, "y").await?;
        db.set_name(FIELD, "other-key").await?;
        assert_tree(&db, X, r#"{:kind :var :name "y"}"#).await;
        assert!(
            matches!(db.node(FIELD).await?, Node::Field { name, .. } if name.as_str() == "other-key")
        );
        assert!(matches!(
            db.set_name(X, "if").await,
            Err(Error::Db(db::Error::InvalidName(_)))
        ));
        assert!(matches!(
            db.set_name(FN, "g").await,
            Err(Error::WrongKind { .. })
        ));
        Ok(())
    }

    #[tokio::test]
    async fn set_op_changes_operators_of_the_same_arity() -> Result<()> {
        let db = setup().await;
        db.set_op(PLUS, "<=").await?;
        assert!(matches!(
            db.node(PLUS).await?,
            Node::Op {
                op: Operator::Le,
                ..
            }
        ));
        assert!(matches!(
            db.set_op(PLUS, "%").await,
            Err(Error::Db(db::Error::InvalidOperator(_)))
        ));
        // `..` takes two operands and `int->string` one.
        assert!(matches!(
            db.set_op(STROP, "int->string").await,
            Err(Error::Usage(_))
        ));
        assert!(matches!(
            db.set_op(STROP, "upcase").await,
            Err(Error::Db(db::Error::InvalidStringOp(_)))
        ));
        let n = db.insert_string_operation("int->string", &[ONE]).await?;
        db.set_op(n, "string->fennel").await?;
        assert!(matches!(
            db.node(n).await?,
            Node::StrOp {
                op: StringOp::StringToFennel,
                ..
            }
        ));
        assert!(matches!(
            db.set_op(LIST, "+").await,
            Err(Error::WrongKind { .. })
        ));
        Ok(())
    }

    #[tokio::test]
    async fn set_params_and_set_names_rename_binders() -> Result<()> {
        let db = setup().await;
        db.set_params(FN, &["a", "b"]).await?;
        assert!(matches!(db.node(FN).await?, Node::Fn { params, body: PLUS } if params.len() == 2));
        db.set_params(FN, &[]).await?;
        assert!(matches!(db.node(FN).await?, Node::Fn { params, .. } if params.is_empty()));
        assert!(matches!(
            db.set_params(FN, &["a", "a"]).await,
            Err(Error::Db(db::Error::DuplicateName(_)))
        ));
        assert!(matches!(
            db.set_params(LET, &["a"]).await,
            Err(Error::WrongKind { .. })
        ));

        db.set_names(LET, &["g", "t"]).await?;
        let Node::Let { bindings, .. } = db.node(LET).await? else {
            panic!("still a let")
        };
        assert_eq!((bindings[0].0.as_str(), bindings[1].0.as_str()), ("g", "t"));
        let err = db.set_names(LET, &["g"]).await.unwrap_err();
        assert!(
            matches!(
                err,
                Error::NameCount {
                    expected: 2,
                    actual: 1,
                    ..
                }
            ),
            "{err}"
        );
        assert!(matches!(
            db.set_names(LET, &["g", "g"]).await,
            Err(Error::Db(db::Error::DuplicateName(_)))
        ));
        assert!(matches!(
            db.set_names(FN, &["a"]).await,
            Err(Error::WrongKind { .. })
        ));
        Ok(())
    }

    #[tokio::test]
    async fn edits_keep_the_root_id_and_export_the_result() -> Result<()> {
        let db = setup().await;
        db.set_value(ONE, "2").await?;
        db.set_op(PLUS, "*").await?;
        let exported = db.export(LET).await?;
        assert!(exported.contains(r#"{:kind :op :op "*""#), "{exported}");
        assert!(exported.contains("{:kind :int :value 2}"), "{exported}");
        // The edited tree imports back unchanged.
        let copy = Database::open_in_memory().await?;
        let root = copy.import(&exported).await.unwrap();
        assert_eq!(copy.export(root).await?, exported);
        Ok(())
    }

    /// The message of an `Error::BadPosition`, which `r` must be.
    fn position(r: Result<()>) -> String {
        match r {
            Err(err @ Error::BadPosition { .. }) => err.to_string(),
            other => panic!("{other:?}"),
        }
    }

    /// The IDs of a tree built from the Fennel-form kinds:
    ///
    /// ```fennel
    /// (fn f [x]
    ///   (let [t {:a 1 :b 2}] (each [k v (pairs t)] (set x.y v)) (+ x 1 2)))
    /// ```
    struct Forms {
        one: i64,
        x: i64,
        table: i64,
        each: i64,
        set: i64,
        plus: i64,
        let_: i64,
        fn_: i64,
    }

    async fn forms(db: &Database) -> Forms {
        let one = db.insert_literal(1).await.unwrap();
        let two = db.insert_literal(2).await.unwrap();
        let table = db.insert_table(&[("a", one), ("b", two)]).await.unwrap();
        let pairs = db.insert_sym("pairs").await.unwrap();
        let t = db.insert_sym("t").await.unwrap();
        let iterate = db.insert_call(pairs, &[t]).await.unwrap();
        let field = db.insert_sym("x.y").await.unwrap();
        let v = db.insert_sym("v").await.unwrap();
        let set = db.insert_set(field, v).await.unwrap();
        let each = db.insert_each(&["k", "v"], iterate, &[set]).await.unwrap();
        let x = db.insert_sym("x").await.unwrap();
        let plus = db.insert_fennel_op("+", &[x, one, two]).await.unwrap();
        let let_ = db
            .insert_fennel_let(&[("t", table)], &[each, plus])
            .await
            .unwrap();
        let fn_ = db
            .insert_fennel_fn(Some("f"), &["x"], &[let_])
            .await
            .unwrap();
        Forms {
            one,
            x,
            table,
            each,
            set,
            plus,
            let_,
            fn_,
        }
    }

    #[tokio::test]
    async fn insert_and_remove_child_work_on_fennel_bodies_and_entries() -> Result<()> {
        let db = Database::open_in_memory().await?;
        let f = forms(&db).await;
        let n = db.insert_nil().await?;

        // A fennel-let takes a binding with --name and a body expression
        // without; position 2 is both just after the binding and the start
        // of the body.
        db.insert_child(f.let_, 2, n, Some("u")).await?;
        db.insert_child(f.let_, 3, n, None).await?;
        let Node::FennelLet { bindings, body } = db.node(f.let_).await? else {
            panic!("still a fennel-let")
        };
        assert_eq!(bindings.len(), 2);
        assert_eq!(body, [n, f.each, f.plus]);
        assert!(position(db.insert_child(f.let_, 4, n, Some("w")).await).contains("use 1 to 3"),);
        assert!(position(db.insert_child(f.let_, 1, n, None).await).contains("use 3 to 6"));
        db.remove_child(f.let_, 2).await?;
        db.remove_child(f.let_, 2).await?;
        let usage = db.remove_child(f.let_, 1).await.unwrap_err().to_string();
        assert!(usage.contains("replace the let with its body"), "{usage}");

        // A table entry needs a key, distinct from the others.
        db.insert_child(f.table, 3, n, Some("c d")).await?;
        assert!(matches!(
            db.insert_child(f.table, 1, n, Some("a")).await,
            Err(Error::Db(db::Error::DuplicateKey(_)))
        ));
        assert!(matches!(
            db.insert_child(f.table, 1, n, None).await,
            Err(Error::Usage(_))
        ));
        db.remove_child(f.table, 1).await?;
        let Node::Table(entries) = db.node(f.table).await? else {
            panic!("still a table")
        };
        let keys: Vec<&str> = entries.iter().map(|(k, _)| k.as_str()).collect();
        assert_eq!(keys, ["b", "c d"]);

        // Bodies keep one expression; operators keep their arity.
        db.insert_child(f.each, 2, n, None).await?;
        db.remove_child(f.each, 3).await?;
        assert!(position(db.remove_child(f.each, 1).await).contains("use 2 to 2"));
        assert!(matches!(
            db.remove_child(f.each, 2).await,
            Err(Error::Usage(_))
        ));
        db.remove_child(f.plus, 3).await?;
        assert!(matches!(
            db.remove_child(f.plus, 1).await,
            Err(Error::Usage(_))
        ));
        let not = db.insert_fennel_op("not", &[n]).await?;
        assert!(matches!(
            db.insert_child(not, 1, n, None).await,
            Err(Error::Usage(_))
        ));
        assert!(matches!(
            db.insert_child(f.set, 1, n, None).await,
            Err(Error::WrongKind { kind: "set", .. })
        ));
        Ok(())
    }

    #[tokio::test]
    async fn field_edits_work_on_fennel_forms() -> Result<()> {
        let db = Database::open_in_memory().await?;
        let f = forms(&db).await;

        // Names: a symbol, a function's own name, and binders.
        db.set_name(f.x, "string.format").await?;
        assert_eq!(
            db.node(f.x).await?,
            Node::Sym(Symbol::reference("string.format").unwrap())
        );
        assert!(matches!(
            db.set_name(f.x, "eval-compiler").await,
            Err(Error::Db(db::Error::InvalidSymbol(_)))
        ));
        db.set_name(f.fn_, "g").await?;
        assert!(
            matches!(db.node(f.fn_).await?, Node::FennelFn { name: Some(n), .. } if n.as_str() == "g")
        );
        db.clear_name(f.fn_).await?;
        assert!(matches!(
            db.node(f.fn_).await?,
            Node::FennelFn { name: None, .. }
        ));
        assert!(matches!(
            db.clear_name(f.x).await,
            Err(Error::WrongKind { kind: "sym", .. })
        ));
        assert!(matches!(
            db.set_name(f.fn_, "a.b").await,
            Err(Error::Db(db::Error::InvalidSymbol(_)))
        ));
        let local = db.insert_local("a", f.one).await?;
        db.set_name(local, "b").await?;
        assert!(matches!(db.node(local).await?, Node::Local { name, .. } if name.as_str() == "b"));

        db.set_params(f.fn_, &["p", "q?"]).await?;
        assert!(matches!(
            db.set_params(f.fn_, &["p", "p"]).await,
            Err(Error::Db(db::Error::DuplicateName(_)))
        ));
        assert!(matches!(
            db.set_params(f.fn_, &["macro"]).await,
            Err(Error::Db(db::Error::InvalidSymbol(_)))
        ));

        // set-names renames a let's bindings and a table's keys in place,
        // and sets an each's names to any number.
        db.set_names(f.let_, &["tbl"]).await?;
        assert!(matches!(
            db.set_names(f.let_, &["a", "b"]).await,
            Err(Error::NameCount {
                expected: 1,
                actual: 2,
                ..
            })
        ));
        db.set_names(f.table, &["x y", ""]).await?;
        assert!(matches!(
            db.set_names(f.table, &["k", "k"]).await,
            Err(Error::Db(db::Error::DuplicateKey(_)))
        ));
        db.set_names(f.each, &["v"]).await?;
        assert!(matches!(
            db.set_names(f.each, &[]).await,
            Err(Error::Db(db::Error::EmptyEach))
        ));
        let exported = db.export(f.fn_).await?;
        assert!(
            exported.starts_with("{:kind :fennel-fn :params [\"p\" \"q?\"] :children [\n{:kind :fennel-let :names [\"tbl\"]"),
            "{exported}"
        );
        assert!(
            exported.contains("{:kind :table :keys [\"x y\" \"\"]"),
            "{exported}"
        );
        assert!(
            exported.contains("{:kind :each :names [\"v\"]"),
            "{exported}"
        );

        // Operators change in place when the operand count still fits.
        db.set_op(f.plus, "*").await?;
        assert!(matches!(db.set_op(f.plus, "%").await, Err(Error::Usage(_))));
        assert!(matches!(
            db.set_op(f.plus, "length").await,
            Err(Error::Usage(_))
        ));
        assert!(matches!(
            db.set_op(f.plus, "==").await,
            Err(Error::Db(db::Error::InvalidFennelOp(_)))
        ));
        assert!(matches!(
            db.node(f.plus).await?,
            Node::FennelOp {
                op: FennelOp::Mul,
                ..
            }
        ));
        Ok(())
    }

    #[tokio::test]
    async fn a_set_target_stays_a_sym_or_dot() -> Result<()> {
        let db = Database::open_in_memory().await?;
        let f = forms(&db).await;
        let field = db.node(f.set).await?.children()[0];
        assert!(matches!(
            db.set_child(f.set, 1, f.one).await,
            Err(Error::Db(db::Error::BadSetTarget { kind: "int", .. }))
        ));
        assert!(matches!(
            db.replace(field, f.one).await,
            Err(Error::Db(db::Error::BadSetTarget { .. }))
        ));
        let t = db.insert_sym("t").await?;
        let key = db.insert_string("k").await?;
        let dot = db.insert_dot(t, &[key]).await?;
        db.set_child(f.set, 1, dot).await?;
        db.replace(dot, f.x).await?;
        assert_eq!(db.node(f.set).await?.children()[0], f.x);
        // The value is any expression.
        db.set_child(f.set, 2, f.one).await?;
        Ok(())
    }
}
