//! Check a tree against the export format by running the checker.
//!
//! `check.fnl`, embedded here with `include_str!`, is the checker
//! (`programs/check.al.fnl`) compiled by the seed. It holds the rules for
//! a valid tree. `al import` runs it from the Al CLI; this wrapper is the
//! harness for the checker's tests until they move to Fennel.

use al_lib::import::Data;

use crate::fennel::{self, Program, apply};

/// The checked-in checker, compiled.
pub const CHECK: &str = include_str!("../check.fnl");

const CHECKER: Program = Program {
    source: CHECK,
    name: "the checker",
    purpose: "check a tree",
};

#[derive(Debug, thiserror::Error)]
pub enum CheckError {
    /// The tree breaks a rule: the checker's message, a newline, and the
    /// path from the root to the node, one node per line.
    #[error("{0}")]
    Invalid(String),
    /// The checker itself failed, which is a bug in it, not in the tree.
    #[error(transparent)]
    Fennel(#[from] fennel::Error),
}

/// Checks the tree in `data`. [`Data`] comes only from
/// [`al_lib::import::read`], which accepts nothing but data, so its text
/// can't run as code when [`apply`] puts it in Fennel source.
pub fn check(data: &Data) -> Result<(), CheckError> {
    // A newline, so that a comment on the file's last line ends before the
    // source `apply` puts after the tree.
    let result = apply(&CHECKER, &format!("{}\n", data.source()))?;
    if result.is_empty() {
        Ok(())
    } else {
        Err(CheckError::Invalid(result))
    }
}
