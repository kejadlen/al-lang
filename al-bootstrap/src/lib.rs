//! The self-hosted Al compiler and the tooling that builds it.
//!
//! [`compiler::compiler`] is the compiler as an Al program; [`expr`] holds
//! the constructors it is written with and inserts it into a database.
//! `driver.fnl` runs a compiled compiler on an exported tree, and the
//! `bootstrap` recipe in the justfile checks the fixed point.

pub mod compiler;
pub mod expr;
