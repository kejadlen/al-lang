//! The Al programs that Al's tools run, the tooling that builds them, and
//! `al compile` and `al show`.
//!
//! [`compiler::compiler`] is the compiler as an Al program and
//! [`printer::printer`] is the show program; [`expr`] holds the constructors
//! they are written with and inserts them into a database, and [`prelude`]
//! the helpers both bind. `seed.fnl` is the compiler compiled by itself, and
//! [`compile`] runs it, which is how `al compile` works. `show.fnl` is the
//! show program compiled by the seed, and [`show`] runs it the same way.
//! `driver.fnl` runs a compiled compiler on an exported tree, and the
//! `bootstrap` recipe in the justfile runs `bootstrap.sh`, which checks that
//! the seed compiles the compiler to itself and the show program to
//! `show.fnl`.
//!
//! `al compile` and `al show` live here rather than in al-lib because they
//! embed generated programs, and the tooling that generates them (this
//! crate) depends on al-lib: al-cli depends on this crate, which depends on
//! al-lib, so there is no cycle.

pub mod compile;
pub mod compiler;
pub mod expr;
pub mod fennel;
pub mod prelude;
pub mod printer;
pub mod show;
