//! The self-hosted Al compiler, the tooling that builds it, and `al compile`.
//!
//! [`compiler::compiler`] is the compiler as an Al program; [`expr`] holds
//! the constructors it is written with and inserts it into a database.
//! `seed.fnl` is that program compiled by itself, and [`compile`] runs it,
//! which is how `al compile` works. `driver.fnl` runs a compiled compiler on
//! an exported tree, and the `bootstrap` recipe in the justfile runs
//! `bootstrap.sh`, which checks that the seed compiles the compiler to
//! itself.
//!
//! `al compile` lives here rather than in al-lib because it embeds the seed,
//! and the seed's tooling (this crate) depends on al-lib: al-cli depends on
//! this crate, which depends on al-lib, so there is no cycle.

pub mod compile;
pub mod compiler;
pub mod expr;
