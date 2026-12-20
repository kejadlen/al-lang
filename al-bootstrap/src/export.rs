//! `al export`: lay a subtree out as an export file by running the export
//! program.
//!
//! `export.fnl`, embedded here with `include_str!`, is the export program
//! (`programs/export.al.fnl`) compiled by the seed. [`export`] loads the
//! subtree and runs it with [`crate::fennel::apply`]. The layout is in
//! `programs/README.md`.

use al_lib::db::Database;

pub use crate::fennel::{Error, Result};
use crate::fennel::{Program, apply};

/// The checked-in export program, compiled.
pub const EXPORT: &str = include_str!("../export.fnl");

const EXPORTER: Program = Program {
    source: EXPORT,
    name: "the export program",
    purpose: "export",
};

/// Returns the subtree rooted at `entity_id` as an export file, with no
/// trailing newline.
pub async fn export(db: &Database, entity_id: i64) -> Result<String> {
    apply(&EXPORTER, &db.load(entity_id).await?)
}
