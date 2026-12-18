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
//!   child count varies (list elements, call arguments, and let bindings).
//! - Fields: [`set_value`](Database::set_value),
//!   [`set_name`](Database::set_name), [`set_op`](Database::set_op),
//!   [`set_params`](Database::set_params), and
//!   [`set_names`](Database::set_names).
//!
//! Changing a node's kind is a `replace` with a node built by `insert-*` or
//! `import`. Every edit checks that the result is still a well-formed tree:
//! child counts fit the kind, names are valid and distinct, and no node ends
//! up inside its own subtree.

use sqlx::SqliteConnection;

use crate::db::{self, Database, Operator};
use crate::name::Name;
use crate::node::Node;
use crate::strings::StringOp;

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
        "entity {id} binds {expected} names, but {actual} were given; to add or remove a binding, use insert-child or remove-child"
    )]
    NameCount {
        id: i64,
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

/// The kind's name as `:kind` in the export.
pub(crate) fn kind_name(node: &Node) -> &'static str {
    match node {
        Node::Int(_) => "int",
        Node::Bool(_) => "bool",
        Node::Op { .. } => "op",
        Node::If { .. } => "if",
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
    }
}

/// The node's children in store order, as `export` lists them.
pub(crate) fn children_of(node: &Node) -> Vec<i64> {
    match node {
        Node::Int(_) | Node::Bool(_) | Node::Str(_) | Node::Var(_) => Vec::new(),
        Node::Op { operands, .. } | Node::StrOp { operands, .. } => operands.clone(),
        Node::If {
            condition,
            then_branch,
            else_branch,
        } => vec![*condition, *then_branch, *else_branch],
        Node::Fn { body, .. } => vec![*body],
        Node::Call { callee, args } => std::iter::once(*callee).chain(args.clone()).collect(),
        Node::Let { bindings, body } => bindings
            .iter()
            .map(|(_, value)| *value)
            .chain(std::iter::once(*body))
            .collect(),
        Node::List(elements) => elements.clone(),
        Node::Index { list, index } => vec![*list, *index],
        Node::Length(list) => vec![*list],
        Node::Concat { left, right } => vec![*left, *right],
        Node::Field { table, .. } => vec![*table],
    }
}

fn distinct(names: &[&str]) -> Result<Vec<Name>> {
    let mut out: Vec<Name> = Vec::with_capacity(names.len());
    for s in names {
        let name: Name = s.parse().map_err(db::Error::from)?;
        if out.contains(&name) {
            return Err(db::Error::DuplicateName(name).into());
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
    /// call's callee and a let's body.
    pub async fn set_child(&self, parent: i64, position: usize, child: i64) -> Result<()> {
        let node = self.node(parent).await?;
        let mut children = children_of(&node);
        if position == 0 || position > children.len() {
            return Err(Error::BadPosition {
                id: parent,
                kind: kind_name(&node),
                position,
                command: "set-child",
                allowed: match children.len() {
                    0 => "it has no children".to_string(),
                    n => format!("its children are at positions 1 to {n}"),
                },
            });
        }
        self.check_can_hold(parent, child).await?;
        children[position - 1] = child;
        self.rewrite(parent, Some(&children), None).await
    }

    /// Puts `new` everywhere `old` is a child, and returns how many places
    /// changed. `old` itself is unchanged and no longer in those trees.
    pub async fn replace(&self, old: i64, new: i64) -> Result<usize> {
        let places = self.parents(old).await?;
        if places.is_empty() {
            return Err(Error::NoParent(old));
        }
        for &(parent, _) in &places {
            self.check_can_hold(parent, new).await?;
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
    /// child there and those after it one position later. A list takes an
    /// element at 1 to its length + 1; a call takes an argument at 2 (just
    /// after the callee) to its length + 1. A let takes a new binding of
    /// `name` to `child` at 1 to its number of bindings + 1, the last being
    /// just before the body; `name` is required for a let and refused for
    /// the others.
    pub async fn insert_child(
        &self,
        parent: i64,
        position: usize,
        child: i64,
        name: Option<&str>,
    ) -> Result<()> {
        let node = self.node(parent).await?;
        let kind = kind_name(&node);
        let mut children = children_of(&node);
        let (first, last, mut names) = match &node {
            Node::List(_) => (1, children.len() + 1, None),
            Node::Call { .. } => (2, children.len() + 1, None),
            Node::Let { bindings, .. } => (
                1,
                bindings.len() + 1,
                Some(bindings.iter().map(|(n, _)| n.clone()).collect::<Vec<_>>()),
            ),
            _ => {
                return Err(Error::WrongKind {
                    id: parent,
                    kind,
                    command: "insert-child",
                    expected: "list, call, and let nodes (other kinds have a fixed number of children)",
                });
            }
        };
        if position < first || position > last {
            return Err(Error::BadPosition {
                id: parent,
                kind,
                position,
                command: "insert-child",
                allowed: format!("use {first} to {last}"),
            });
        }
        match (&mut names, name) {
            (Some(names), Some(name)) => {
                let name: Name = name.parse().map_err(db::Error::from)?;
                if names.contains(&name) {
                    return Err(db::Error::DuplicateName(name).into());
                }
                names.insert(position - 1, name);
            }
            (Some(_), None) => {
                return Err(Error::Usage(format!(
                    "entity {parent} is a `let` node, so the new binding needs a name (--name)"
                )));
            }
            (None, Some(_)) => {
                return Err(Error::Usage(format!(
                    "entity {parent} is {} `{kind}` node, whose children have no names; drop --name",
                    article(kind)
                )));
            }
            (None, None) => {}
        }
        self.check_can_hold(parent, child).await?;
        children.insert(position - 1, child);
        self.rewrite(parent, Some(&children), names.as_deref())
            .await
    }

    /// Removes the child at `position`, moving those after it one position
    /// earlier: a list element, a call argument (not the callee), or a let
    /// binding (its name and value; not the body, and not the last binding).
    pub async fn remove_child(&self, parent: i64, position: usize) -> Result<()> {
        let node = self.node(parent).await?;
        let kind = kind_name(&node);
        let mut children = children_of(&node);
        let (first, last, mut names) = match &node {
            Node::List(_) => (1, children.len(), None),
            Node::Call { .. } => (2, children.len(), None),
            Node::Let { bindings, .. } if bindings.len() > 1 => (
                1,
                bindings.len(),
                Some(bindings.iter().map(|(n, _)| n.clone()).collect::<Vec<_>>()),
            ),
            Node::Let { .. } => {
                return Err(Error::Usage(format!(
                    "entity {parent} binds one name, and a let must bind at least one; replace the let with its body instead"
                )));
            }
            _ => {
                return Err(Error::WrongKind {
                    id: parent,
                    kind,
                    command: "remove-child",
                    expected: "list, call, and let nodes (other kinds have a fixed number of children)",
                });
            }
        };
        if position < first || position > last {
            return Err(Error::BadPosition {
                id: parent,
                kind,
                position,
                command: "remove-child",
                allowed: if first > last {
                    "it has nothing to remove".to_string()
                } else {
                    format!("use {first} to {last}")
                },
            });
        }
        children.remove(position - 1);
        if let Some(names) = &mut names {
            names.remove(position - 1);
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
                    kind: kind_name(&other),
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

    /// Renames a `var` node, or changes the key a `field` node reads.
    pub async fn set_name(&self, id: i64, name: &str) -> Result<()> {
        let node = self.node(id).await?;
        let (Node::Var(_) | Node::Field { .. }) = node else {
            return Err(Error::WrongKind {
                id,
                kind: kind_name(&node),
                command: "set-name",
                expected: "var and field nodes (use set-params for fn and set-names for let)",
            });
        };
        let name: Name = name.parse().map_err(db::Error::from)?;
        self.rewrite(id, None, Some(&[name])).await
    }

    /// Changes the operator of an `op` node, or of a `strop` node to one
    /// with the same number of operands.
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
                    kind: kind_name(&other),
                    command: "set-op",
                    expected: "op and strop nodes",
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

    /// Replaces a `fn` node's parameters. The body is unchanged, so
    /// variables in it that named a removed parameter now refer to whatever
    /// encloses the function.
    pub async fn set_params(&self, id: i64, params: &[&str]) -> Result<()> {
        let node = self.node(id).await?;
        let Node::Fn { .. } = node else {
            return Err(Error::WrongKind {
                id,
                kind: kind_name(&node),
                command: "set-params",
                expected: "fn nodes",
            });
        };
        let params = distinct(params)?;
        self.rewrite(id, None, Some(&params)).await
    }

    /// Renames the bindings of a `let` node, one name per binding in order.
    /// Variables that refer to the old names are unchanged.
    pub async fn set_names(&self, id: i64, names: &[&str]) -> Result<()> {
        let node = self.node(id).await?;
        let Node::Let { bindings, .. } = &node else {
            return Err(Error::WrongKind {
                id,
                kind: kind_name(&node),
                command: "set-names",
                expected: "let nodes",
            });
        };
        if names.len() != bindings.len() {
            return Err(Error::NameCount {
                id,
                expected: bindings.len(),
                actual: names.len(),
            });
        }
        let names = distinct(names)?;
        self.rewrite(id, None, Some(&names)).await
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
    async fn rewrite(
        &self,
        id: i64,
        children: Option<&[i64]>,
        names: Option<&[Name]>,
    ) -> Result<()> {
        let mut tx = self.pool.begin().await.map_err(db::Error::from)?;
        rewrite_rows(&mut tx, id, children, names)
            .await
            .map_err(db::Error::from)?;
        tx.commit().await.map_err(db::Error::from)?;
        Ok(())
    }
}

async fn rewrite_rows(
    conn: &mut SqliteConnection,
    id: i64,
    children: Option<&[i64]>,
    names: Option<&[Name]>,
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
                .bind(name.as_str())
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
}
