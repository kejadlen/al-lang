//! Hand a stored tree to the Al programs.
//!
//! [`Database::load`] writes a subtree as a loaded tree: the node tables of
//! the export format (see "Contracts" in
//! docs/plans/2026-12-18-bootstrap-design.md), each with its entity ID as
//! `:id`, on one line with no comments. Every Al program that reads the
//! store reads this: the export program lays it out as an export file, the
//! outline program draws `al tree`, and the compiler and the show program
//! read it as they would an export. [`Database::chains`] gives `al path`'s
//! chains of ancestors the same way. When Al reads SQLite itself, its own
//! code builds these tables, and this module goes away.

use crate::db::{Database, Result};
use crate::node::Node;
use crate::strings::fennel_string;

/// The deepest tree [`Database::load`] gives, counting the root as 1.
/// The Al programs get a tree as Fennel source, and Lua's parser can't
/// read table constructors nested much past 190 levels (two per node);
/// this leaves room. When Al reads SQLite itself, the limit goes away.
pub const MAX_TREE_DEPTH: usize = 64;

/// The most chains [`Database::chains`] gives for a node shared in many
/// places.
pub const MAX_PATHS: usize = 20;

/// `:kind`'s value: a `:keyword` for a word such as `let`, and a
/// quoted string for an operator such as `"not="` or `"."`.
pub(crate) fn kind_key(kind: &str) -> String {
    if kind.bytes().all(|b| b.is_ascii_lowercase() || b == b'-') {
        format!(":{kind}")
    } else {
        format!("\"{kind}\"")
    }
}

/// `["a" "b"]`. Neither names nor symbols can hold a quote or a backslash,
/// so they need no escaping.
fn name_list<'a>(names: impl IntoIterator<Item = &'a str>) -> String {
    let quoted: Vec<String> = names.into_iter().map(|n| format!("\"{n}\"")).collect();
    format!("[{}]", quoted.join(" "))
}

/// How an integer is written. Lua reads `9223372036854775808` as a float
/// before negating it, so the smallest integer is written as a subtraction,
/// which Lua evaluates on integers.
fn int_literal(v: i64) -> String {
    if v == i64::MIN {
        "(- -9223372036854775807 1)".to_string()
    } else {
        v.to_string()
    }
}

/// `{:id ID :kind KIND` and the node's fields other than its children,
/// with no closing brace.
fn head(id: i64, node: &Node) -> String {
    let fields = match node {
        Node::Int(v) => format!(" :value {}", int_literal(*v)),
        Node::Bool(v) => format!(" :value {v}"),
        Node::Str(v) => format!(" :value {}", fennel_string(v)),
        Node::Sym(name)
        | Node::Local { name, .. }
        | Node::Var { name, .. }
        | Node::For { name, .. } => format!(" :name \"{name}\""),
        Node::Fn { name, params, .. } => {
            let name = match name {
                Some(name) => format!(" :name \"{name}\""),
                None => String::new(),
            };
            format!(
                "{name} :params {}",
                name_list(params.iter().map(|p| p.as_str()))
            )
        }
        Node::Let { bindings, .. } => {
            format!(
                " :names {}",
                name_list(bindings.iter().map(|(n, _)| n.as_str()))
            )
        }
        Node::Each { names, .. } => {
            format!(" :names {}", name_list(names.iter().map(|n| n.as_str())))
        }
        Node::Table(entries) => {
            let keys: Vec<String> = entries.iter().map(|(key, _)| fennel_string(key)).collect();
            format!(" :keys [{}]", keys.join(" "))
        }
        _ => String::new(),
    };
    format!("{{:id {id} :kind {}{fields}", kind_key(node.kind_name()))
}

fn is_leaf(node: &Node) -> bool {
    matches!(
        node,
        Node::Int(_) | Node::Bool(_) | Node::Str(_) | Node::Nil | Node::Sym(_)
    )
}

impl Database {
    /// Returns the subtree rooted at `entity_id` as a loaded tree, a Fennel
    /// table literal on one line. A leaf (`int`, `bool`, `str`, `nil`,
    /// `sym`) has no `:children`; every other node has them, `[]` when
    /// there are none. A tree deeper than [`MAX_TREE_DEPTH`] is
    /// [`crate::db::Error::TooDeep`].
    pub async fn load(&self, entity_id: i64) -> Result<String> {
        // Walked with an explicit stack: async recursion overflows a test
        // thread's 2 MB stack before the import depth limit in a debug build.
        enum Step {
            Node(i64, usize),
            Text(&'static str),
        }
        let mut out = String::new();
        let mut pending = vec![Step::Node(entity_id, 1)];
        while let Some(step) = pending.pop() {
            let (id, depth) = match step {
                Step::Text(text) => {
                    out.push_str(text);
                    continue;
                }
                Step::Node(id, depth) => (id, depth),
            };
            if depth > MAX_TREE_DEPTH {
                return Err(crate::db::Error::TooDeep(entity_id));
            }
            let node = self.node(id).await?;
            out.push_str(&head(id, &node));
            if is_leaf(&node) {
                out.push('}');
                continue;
            }
            out.push_str(" :children [");
            pending.push(Step::Text("]}"));
            for (i, child) in node.children().into_iter().enumerate().rev() {
                pending.push(Step::Node(child, depth + 1));
                if i > 0 {
                    pending.push(Step::Text(" "));
                }
            }
        }
        Ok(out)
    }

    /// Returns each chain of ancestors from a root down to `entity_id`, for
    /// `al path`: `{:chains [CHAIN ...] :more BOOL :limit MAX_PATHS}`, where
    /// a chain is a sequence of node heads (a loaded node without its
    /// children), root first. Each head but the last has `:position`, where
    /// the next node in the chain sits among its children. A node with
    /// several parents is reached by several chains. Past [`MAX_PATHS`]
    /// chains, the rest are left out and `:more` is true.
    pub async fn chains(&self, entity_id: i64) -> crate::edit::Result<String> {
        self.node(entity_id).await?;
        // Chains are built leaf first, each entry the node and its position
        // in the next entry. Explicit stack, as in `load`.
        let mut done: Vec<Vec<(i64, Option<usize>)>> = Vec::new();
        let mut more = false;
        let mut pending = vec![vec![(entity_id, None)]];
        while let Some(chain) = pending.pop() {
            let (top, _) = *chain.last().expect("chains are never empty");
            let parents = self.parents(top).await?;
            if parents.is_empty() {
                if done.len() == MAX_PATHS {
                    more = true;
                    break;
                }
                done.push(chain);
                continue;
            }
            for (parent, position) in parents.into_iter().rev() {
                let mut next = chain.clone();
                next.last_mut().expect("chains are never empty").1 = Some(position);
                next.push((parent, None));
                pending.push(next);
            }
        }
        let mut chains = Vec::new();
        for chain in &done {
            // Root first. The entry after a node in `chain` holds where that
            // node sits in it.
            let mut heads = Vec::new();
            for (i, &(id, _)) in chain.iter().enumerate().rev() {
                let mut text = head(id, &self.node(id).await?);
                if let Some(position) = i.checked_sub(1).and_then(|below| chain[below].1) {
                    text.push_str(&format!(" :position {position}"));
                }
                text.push('}');
                heads.push(text);
            }
            chains.push(format!("[{}]", heads.join(" ")));
        }
        Ok(format!(
            "{{:chains [{}] :more {more} :limit {MAX_PATHS}}}",
            chains.join(" ")
        ))
    }
}

/// For tests: the loaded tree at `id` without its `:id` fields, which
/// compares equal across databases and imports back as the same tree.
#[cfg(test)]
pub(crate) async fn shape(db: &Database, id: i64) -> Result<String> {
    let loaded = db.load(id).await?;
    let mut out = String::with_capacity(loaded.len());
    let mut rest = loaded.as_str();
    while let Some(at) = rest.find("{:id ") {
        out.push_str(&rest[..=at]);
        rest = &rest[at + "{:id ".len()..];
        let end = rest.find(' ').expect("an ID is followed by :kind");
        rest = &rest[end + 1..];
    }
    out.push_str(rest);
    Ok(out)
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::db::Error;

    #[tokio::test]
    async fn loads_a_tree_on_one_line_with_ids() -> Result<()> {
        let db = Database::open_in_memory().await?;
        let x = db.insert_sym("x").await?;
        let min = db.insert_literal(i64::MIN).await?;
        let s = db.insert_string("a\"\n").await?;
        let list = db.insert_list(&[]).await?;
        let table = db.insert_table(&[("k", s), ("", list)]).await?;
        let f = db.insert_fn(Some("f"), &["x"], &[x, min, table]).await?;
        assert_eq!(
            db.load(f).await?,
            format!(
                "{{:id {f} :kind :fn :name \"f\" :params [\"x\"] :children [{{:id {x} :kind :sym :name \"x\"}} {{:id {min} :kind :int :value (- -9223372036854775807 1)}} {{:id {table} :kind :table :keys [\"k\" \"\"] :children [{{:id {s} :kind :str :value \"a\\\"\\n\"}} {{:id {list} :kind :list :children []}}]}}]}}"
            )
        );
        assert_eq!(
            shape(&db, f).await?,
            "{:kind :fn :name \"f\" :params [\"x\"] :children [{:kind :sym :name \"x\"} {:kind :int :value (- -9223372036854775807 1)} {:kind :table :keys [\"k\" \"\"] :children [{:kind :str :value \"a\\\"\\n\"} {:kind :list :children []}]}]}"
        );
        Ok(())
    }

    #[tokio::test]
    async fn chains_give_each_path_root_first() -> crate::edit::Result<()> {
        let db = Database::open_in_memory().await?;
        let x = db.insert_sym("x").await?;
        let pair = db.insert_list(&[x, x]).await?;
        let root = db.insert_let(&[("a", pair)], &[x]).await?;
        assert_eq!(
            db.chains(x).await?,
            format!(
                "{{:chains [[{{:id {root} :kind :let :names [\"a\"] :position 1}} {{:id {pair} :kind :list :position 1}} {{:id {x} :kind :sym :name \"x\"}}] [{{:id {root} :kind :let :names [\"a\"] :position 1}} {{:id {pair} :kind :list :position 2}} {{:id {x} :kind :sym :name \"x\"}}] [{{:id {root} :kind :let :names [\"a\"] :position 2}} {{:id {x} :kind :sym :name \"x\"}}]] :more false :limit {MAX_PATHS}}}"
            )
        );
        // Past the cap, the rest are left out.
        let leaf = db.insert_literal(1).await?;
        for _ in 0..MAX_PATHS + 1 {
            db.insert_list(&[leaf]).await?;
        }
        let chains = db.chains(leaf).await?;
        assert_eq!(chains.matches(":kind :int").count(), MAX_PATHS);
        assert!(chains.ends_with(":more true :limit 20}"), "{chains}");
        Ok(())
    }

    #[tokio::test]
    async fn refuses_a_tree_deeper_than_the_programs_take() -> Result<()> {
        let db = Database::open_in_memory().await?;
        let mut node = db.insert_nil().await?;
        for _ in 1..MAX_TREE_DEPTH {
            node = db.insert_list(&[node]).await?;
        }
        db.load(node).await?;
        let deeper = db.insert_list(&[node]).await?;
        assert!(matches!(db.load(deeper).await, Err(Error::TooDeep(id)) if id == deeper));
        Ok(())
    }

    #[tokio::test]
    async fn a_missing_or_malformed_entity_fails() -> Result<()> {
        let db = Database::open_in_memory().await?;
        assert!(matches!(db.load(99).await, Err(Error::EntityNotFound(99))));
        assert!(matches!(
            db.chains(5).await,
            Err(crate::edit::Error::Db(Error::EntityNotFound(5)))
        ));
        sqlx::query("INSERT INTO entities DEFAULT VALUES")
            .execute(&db.pool)
            .await?;
        assert!(matches!(db.load(1).await, Err(Error::NoComponent(1))));
        // A call with no callee and a `.` with no table or key.
        for table in ["calls", "dots"] {
            let db = Database::open_in_memory().await?;
            sqlx::query("INSERT INTO entities DEFAULT VALUES")
                .execute(&db.pool)
                .await?;
            sqlx::query(&format!("INSERT INTO {table} (entity_id) VALUES (1)"))
                .execute(&db.pool)
                .await?;
            assert!(
                matches!(db.load(1).await, Err(Error::MalformedNode(1))),
                "{table}"
            );
        }
        Ok(())
    }
}
