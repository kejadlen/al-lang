//! `al show`: render a subtree as text by running the show program.
//!
//! `show.fnl`, embedded here with `include_str!`, is the show program
//! (`programs/show.al.fnl`) compiled by the seed. [`show`] exports the
//! subtree and runs it with [`crate::fennel::apply`], as `al compile` runs
//! the seed.

use al_lib::db::Database;

pub use crate::fennel::{Error, Result};
use crate::fennel::{Program, apply};

/// The checked-in show program, compiled.
pub const SHOW: &str = include_str!("../show.fnl");

const PRINTER: Program = Program {
    source: SHOW,
    name: "the show program",
    purpose: "show",
};

/// Returns the text for the subtree rooted at `entity_id`.
pub async fn show(db: &Database, entity_id: i64) -> Result<String> {
    show_tree(&db.export_tree(entity_id).await?)
}

/// Shows `tree`, a Fennel table in the shape `al export` prints. The result
/// has no trailing newline.
pub fn show_tree(tree: &str) -> Result<String> {
    apply(&PRINTER, tree)
}
