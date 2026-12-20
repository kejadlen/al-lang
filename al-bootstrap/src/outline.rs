//! `al tree` and `al path`: draw a subtree, or the chains of ancestors
//! above a node, one node per line with its entity ID, by running the
//! outline program.
//!
//! `outline.fnl`, embedded here with `include_str!`, is the outline program
//! (`programs/outline.al.fnl`) compiled by the seed. The lines are
//! described in `programs/README.md`.

use al_lib::db::Database;

use crate::fennel::{Program, apply};

/// The checked-in outline program, compiled.
pub const OUTLINE: &str = include_str!("../outline.fnl");

const OUTLINER: Program = Program {
    source: OUTLINE,
    name: "the outline program",
    purpose: "draw a tree",
};

#[derive(Debug, thiserror::Error)]
pub enum Error {
    #[error(transparent)]
    Fennel(#[from] crate::fennel::Error),
    #[error(transparent)]
    Db(#[from] al_lib::db::Error),
    #[error(transparent)]
    Edit(#[from] al_lib::edit::Error),
}

pub type Result<T> = std::result::Result<T, Error>;

/// Returns the outline of the subtree at `entity_id`, with no trailing
/// newline. With `max_depth`, nodes more than that many levels below the
/// root are left out, and a node whose children are left out ends in `...`.
pub async fn outline(db: &Database, entity_id: i64, max_depth: Option<usize>) -> Result<String> {
    let tree = db.load(entity_id).await?;
    let max_depth = max_depth.map_or("nil".to_string(), |d| d.to_string());
    Ok(apply(
        &OUTLINER,
        &format!("{{:tree {tree} :max-depth {max_depth}}}"),
    )?)
}

/// Returns each chain of ancestors from a root down to `entity_id`, drawn
/// as outline lines, root first.
pub async fn path(db: &Database, entity_id: i64) -> Result<String> {
    Ok(apply(&OUTLINER, &db.chains(entity_id).await?)?)
}
