//! `al compile`: compile a subtree to Fennel by running the seed.
//!
//! The seed (`seed.fnl`, embedded here with `include_str!`) is the Al
//! compiler compiled by itself. [`compile`] exports the subtree and runs the
//! seed on it with [`crate::fennel::apply`], which does what `driver.fnl`
//! does with a compiler and a tree file.
//!
//! The Fennel this produces is described in `programs/README.md`. In Al's
//! original kinds, names get an `al-` prefix, `/` becomes `//`, and a let
//! declares every name with `var` before setting any. The Fennel-form kinds
//! compile to the Fennel form they name, with symbols as written. An
//! unknown node kind compiles to a call to `unknown-node-kind`, which fails
//! when loaded.

use al_lib::db::Database;

pub use crate::fennel::{Error, Result};
use crate::fennel::{Program, apply};

/// The checked-in seed compiler.
pub const SEED: &str = include_str!("../seed.fnl");

const COMPILER: Program = Program {
    source: SEED,
    name: "the seed compiler",
    purpose: "compile",
};

/// Returns a Fennel expression for the subtree rooted at `entity_id`.
pub async fn compile(db: &Database, entity_id: i64) -> Result<String> {
    compile_tree(&db.export(entity_id).await?)
}

/// Compiles `tree`, a Fennel table in the shape `al export` prints, with the
/// seed. The result has no trailing newline.
pub fn compile_tree(tree: &str) -> Result<String> {
    apply(&COMPILER, tree)
}
