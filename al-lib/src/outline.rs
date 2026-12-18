//! `al tree`: one line per node with its entity ID, to find what to edit.
//!
//! `export` and `show` print a tree without IDs, and the edit commands in
//! [`crate::edit`] take IDs, so this is how you find them. Each line is the
//! node's ID, right-aligned, then the node indented two spaces per level,
//! after the position it holds in its parent:
//!
//! ```text
//! 13 let [fact]
//! 10   1 fact: fn [n]
//!  9     1: if
//!  3       1: op <
//!  1         1: var n
//! ```
//!
//! A let's values are labeled with the name each binds, and its body with
//! `body`; a table's values with their keys, as Fennel strings; and the
//! children of `each`, `for`, and `set` with their roles (`iterator`,
//! `start`, `stop`, `step`, `target`, `value`, and `body`). The text after
//! the label is the kind and its fields: `int 5`, `str "a\n"`, `var n`,
//! `sym table.insert`, `op <`, `strop ..`, `fn [x y]`, `fennel-fn f [n]`,
//! `let [a b]`, `each [i v]`, `local x`, `for i`, `field kind`, or the
//! bare kind for the others, such as `do`, `.`, or `+`. Every node is on a
//! line of its own, so `grep` finds a node by name or value and the first
//! word is the ID to edit.

use crate::db::{Database, Result};
use crate::node::Node;
use crate::strings::fennel_string;

impl Database {
    /// Returns the outline of the subtree at `id`, with no trailing newline.
    /// With `max_depth`, nodes more than that many levels below the root
    /// are left out, and a node whose children are left out ends in `...`.
    pub async fn outline(&self, id: i64, max_depth: Option<usize>) -> Result<String> {
        // (id, depth, label, text) in pre-order, walked with an explicit
        // stack: async recursion overflows a test thread's 2 MB stack about
        // 50 levels down in a debug build.
        let mut lines: Vec<(i64, usize, String, String)> = Vec::new();
        let mut pending = vec![(id, 0, String::new())];
        while let Some((id, depth, label)) = pending.pop() {
            let node = self.node(id).await?;
            let children = node.children();
            let cut = max_depth.is_some_and(|max| depth >= max) && !children.is_empty();
            let mut text = node.kind_name().to_string();
            if let Some(detail) = detail(&node) {
                text.push(' ');
                text.push_str(&detail);
            }
            if cut {
                text.push_str(" ...");
            }
            lines.push((id, depth, label, text));
            if cut {
                continue;
            }
            for (i, child) in children.into_iter().enumerate().rev() {
                pending.push((child, depth + 1, label_in(&node, i + 1)));
            }
        }
        Ok(render(&lines))
    }

    /// Returns each chain of ancestors from a root down to `id`, as text.
    ///
    /// A chain is printed like [`Database::outline`] lines, one node per
    /// line and one level deeper each time, ending at `id`. The position on
    /// a line is where that node sits in the line above, so the ID above and
    /// the position are the arguments `set-child` takes. A root is just its
    /// own line. A node with several parents is reached by several chains,
    /// each headed `path N of M`; past [`MAX_PATHS`] chains a note says
    /// more were left out.
    pub async fn path(&self, id: i64) -> crate::edit::Result<String> {
        self.node(id).await?;
        // Chains are built leaf first, each entry the node and its position
        // in the next entry. Explicit stack, as in `outline`.
        let mut done: Vec<Vec<(i64, Option<usize>)>> = Vec::new();
        let mut more = false;
        let mut pending = vec![vec![(id, None)]];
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
        let mut blocks = Vec::new();
        for chain in &done {
            // Root first: the entry after a node holds the position of the
            // node below it, which is what labels that node's line.
            let mut lines = Vec::new();
            let mut label = String::new();
            for (depth, &(id, _)) in chain.iter().rev().enumerate() {
                let node = self.node(id).await?;
                let mut text = node.kind_name().to_string();
                if let Some(detail) = detail(&node) {
                    text.push(' ');
                    text.push_str(&detail);
                }
                lines.push((id, depth, label, text));
                let below = chain.len() - 1 - depth;
                label = match below.checked_sub(1).and_then(|i| chain[i].1) {
                    Some(position) => label_in(&node, position),
                    None => String::new(),
                };
            }
            blocks.push(render(&lines));
        }
        if done.len() > 1 {
            let total = done.len();
            for (i, block) in blocks.iter_mut().enumerate() {
                *block = format!("path {} of {total}\n{block}", i + 1);
            }
        }
        let mut text = blocks.join("\n\n");
        if more {
            text.push_str(&format!(
                "\n\nmore than {MAX_PATHS} paths; the rest are left out"
            ));
        }
        Ok(text)
    }
}

/// The most chains `path` prints for a node shared in many places.
pub const MAX_PATHS: usize = 20;

/// The label before the kind of `parent`'s child at 1-based `position`:
/// the position, then the child's role where the kind's children have
/// different roles. A let's values are labeled with the name each binds,
/// a table's with their keys, and bodies with `body`.
fn label_in(parent: &Node, position: usize) -> String {
    let role: Option<String> = match parent {
        Node::Let { bindings, .. } => Some(match bindings.get(position - 1) {
            Some((name, _)) => name.to_string(),
            None => "body".to_string(),
        }),
        Node::FennelLet { bindings, .. } => Some(match bindings.get(position - 1) {
            Some((name, _)) => name.to_string(),
            None => "body".to_string(),
        }),
        Node::Table(entries) => entries.get(position - 1).map(|(key, _)| fennel_string(key)),
        Node::Each { .. } => Some(if position == 1 { "iterator" } else { "body" }.to_string()),
        Node::For { .. } => Some(
            match position {
                1 => "start",
                2 => "stop",
                3 => "step",
                _ => "body",
            }
            .to_string(),
        ),
        Node::Set { .. } => Some(if position == 1 { "target" } else { "value" }.to_string()),
        _ => None,
    };
    match role {
        Some(role) => format!("{position} {role}: "),
        None => format!("{position}: "),
    }
}

/// Lines of (id, depth, label, text), with the IDs right-aligned.
fn render(lines: &[(i64, usize, String, String)]) -> String {
    let width = lines
        .iter()
        .map(|(id, ..)| id.to_string().len())
        .max()
        .unwrap_or(0);
    let text: Vec<String> = lines
        .iter()
        .map(|(id, depth, label, text)| {
            format!("{id:>width$} {}{label}{text}", "  ".repeat(*depth))
        })
        .collect();
    text.join("\n")
}

/// The node's fields, as the outline shows them after its kind.
fn detail(node: &Node) -> Option<String> {
    let list = |names: Vec<String>| format!("[{}]", names.join(" "));
    match node {
        Node::Int(v) => Some(v.to_string()),
        Node::Bool(v) => Some(v.to_string()),
        Node::Str(v) => Some(fennel_string(v)),
        Node::Var(name) | Node::Field { name, .. } => Some(name.to_string()),
        Node::Op { op, .. } => Some(op.to_string()),
        Node::StrOp { op, .. } => Some(op.to_string()),
        Node::Fn { params, .. } => Some(list(params.iter().map(|p| p.to_string()).collect())),
        Node::Let { bindings, .. } => {
            Some(list(bindings.iter().map(|(n, _)| n.to_string()).collect()))
        }
        Node::Sym(name)
        | Node::Local { name, .. }
        | Node::FennelVar { name, .. }
        | Node::For { name, .. } => Some(name.to_string()),
        Node::FennelFn { name, params, .. } => {
            let params = list(params.iter().map(|p| p.to_string()).collect());
            Some(match name {
                Some(name) => format!("{name} {params}"),
                None => params,
            })
        }
        Node::FennelLet { bindings, .. } => {
            Some(list(bindings.iter().map(|(n, _)| n.to_string()).collect()))
        }
        Node::Each { names, .. } => Some(list(names.iter().map(|n| n.to_string()).collect())),
        _ => None,
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[tokio::test]
    async fn outlines_every_kind_with_ids_and_positions() -> Result<()> {
        let db = Database::open_in_memory().await?;
        let root = db
            .import(
                r#"{:kind :let :names ["f" "s"]
                    :children [{:kind :fn :params ["x" "y"]
                                :children [{:kind :if
                                            :children [{:kind :op :op "<"
                                                        :children [{:kind :var :name "x"}
                                                                   {:kind :int :value -3}]}
                                                       {:kind :bool :value true}
                                                       {:kind :field :name "kind"
                                                        :children [{:kind :var :name "y"}]}]}]}
                               {:kind :strop :op ".."
                                :children [{:kind :str :value "a\"\n"}
                                           {:kind :strop :op "int->string"
                                            :children [{:kind :int :value 1}]}]}
                               {:kind :call
                                :children [{:kind :var :name "f"}
                                           {:kind :list :children []}
                                           {:kind :index
                                            :children [{:kind :length
                                                        :children [{:kind :list :children []}]}
                                                       {:kind :concat
                                                        :children [{:kind :list :children []}
                                                                   {:kind :list :children []}]}]}]}]}"#,
            )
            .await
            .unwrap();
        let expected = r#"22 let [f s]
 8   1 f: fn [x y]
 7     1: if
 3       1: op <
 1         1: var x
 2         2: int -3
 4       2: bool true
 6       3: field kind
 5         1: var y
12   2 s: strop ..
 9     1: str "a\"\n"
11     2: strop int->string
10       1: int 1
21   3 body: call
13     1: var f
14     2: list
20     3: index
16       1: length
15         1: list
19       2: concat
17         1: list
18         2: list"#;
        assert_eq!(db.outline(root, None).await?, expected);

        assert_eq!(
            db.outline(root, Some(1)).await?,
            "22 let [f s]\n 8   1 f: fn [x y] ...\n12   2 s: strop .. ...\n21   3 body: call ..."
        );
        assert_eq!(db.outline(root, Some(0)).await?, "22 let [f s] ...");
        // A leaf at the depth limit has nothing left out.
        assert_eq!(db.outline(1, Some(0)).await?, "1 var x");
        Ok(())
    }

    #[tokio::test]
    async fn outline_of_a_missing_entity_fails() -> Result<()> {
        let db = Database::open_in_memory().await?;
        assert!(matches!(
            db.outline(5, None).await,
            Err(crate::db::Error::EntityNotFound(5))
        ));
        Ok(())
    }
}

#[cfg(test)]
mod path_tests {
    use super::*;

    #[tokio::test]
    async fn path_labels_let_bindings_and_stops_at_the_cap() -> crate::edit::Result<()> {
        let db = Database::open_in_memory().await?;
        let root = db
            .import(
                r#"{:kind :let :names ["f"]
                    :children [{:kind :fn :params ["x"]
                                :children [{:kind :var :name "x"}]}
                               {:kind :call
                                :children [{:kind :var :name "f"}
                                           {:kind :int :value 7}]}]}"#,
            )
            .await
            .unwrap();
        // Ids: x 1, fn 2, f 3, 7 4, call 5, let 6.
        assert_eq!(root, 6);
        assert_eq!(
            db.path(4).await?,
            "6 let [f]\n5   2 body: call\n4     2: int 7"
        );
        assert_eq!(db.path(2).await?, "6 let [f]\n2   1 f: fn [x]");
        assert_eq!(db.path(6).await?, "6 let [f]");

        // A leaf under more parents than the cap prints the cap, then a note.
        let leaf = db.insert_literal(1).await?;
        for _ in 0..MAX_PATHS + 1 {
            db.insert_list(&[leaf]).await?;
        }
        let text = db.path(leaf).await?;
        assert_eq!(text.matches("path ").count(), MAX_PATHS);
        assert!(text.ends_with("the rest are left out"), "{text}");
        Ok(())
    }

    #[tokio::test]
    async fn outlines_fennel_forms_with_their_roles() -> crate::edit::Result<()> {
        let db = Database::open_in_memory().await?;
        let root = db
            .import(
                r#"{:kind :fennel-fn :name "f" :params ["xs"] :children [
{:kind :fennel-var :name "n" :children [{:kind :int :value 0}]}
{:kind :each :names ["_" "v"] :children [
 {:kind :call :children [{:kind :sym :name "ipairs"} {:kind :sym :name "xs"}]}
 {:kind :set :children [{:kind :sym :name "n"} {:kind "+" :children [{:kind :sym :name "n"} {:kind :sym :name "v"}]}]}]}
{:kind :for :name "i" :children [{:kind :int :value 1} {:kind :int :value 2} {:kind :int :value 1} {:kind :nil}]}
{:kind :table :keys ["kind" "a b"] :children [{:kind :str :value "x"} {:kind "." :children [{:kind :sym :name "xs"} {:kind :int :value 1}]}]}
{:kind :fennel-let :names ["y"] :children [{:kind :nil} {:kind :local :name "z" :children [{:kind :nil}]} {:kind :do :children [{:kind :sym :name "y"}]}]}]}"#,
            )
            .await
            .unwrap();
        let expected = r#"28 fennel-fn f [xs]
 2   1: fennel-var n
 1     1: int 0
11   2: each [_ v]
 5     1 iterator: call
 3       1: sym ipairs
 4       2: sym xs
10     2 body: set
 6       1 target: sym n
 9       2 value: +
 7         1: sym n
 8         2: sym v
16   3: for i
12     1 start: int 1
13     2 stop: int 2
14     3 step: int 1
15     4 body: nil
21   4: table
17     1 "kind": str "x"
20     2 "a b": .
18       1: sym xs
19       2: int 1
27   5: fennel-let [y]
22     1 y: nil
24     2 body: local z
23       1: nil
26     3 body: do
25       1: sym y"#;
        assert_eq!(db.outline(root, None).await?, expected);
        assert_eq!(
            db.path(25).await?,
            "28 fennel-fn f [xs]\n27   5: fennel-let [y]\n26     3 body: do\n25       1: sym y"
        );
        Ok(())
    }
}
