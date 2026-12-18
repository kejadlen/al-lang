//! The self-hosted Al compiler and the tooling that builds it.
//!
//! [`compiler::compiler`] is the compiler as an Al program; [`expr`] holds
//! the constructors it is written with and inserts it into a database.
//! `driver.fnl` runs a compiled compiler on an exported tree, and the
//! `bootstrap` recipe in the justfile runs `bootstrap.sh`, which checks that
//! the checked-in `seed.fnl` compiles the compiler to itself.

pub mod compiler;
pub mod expr;
