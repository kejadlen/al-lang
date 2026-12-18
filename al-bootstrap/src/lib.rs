//! `al compile` and `al show`, which run Al programs compiled to Fennel.
//!
//! The programs' source is in `programs/`: `compiler.al.fnl` is the compiler
//! and `show.al.fnl` the show program, each kept in the form `al export`
//! prints and edited through the store (see `programs/README.md`).
//! `seed.fnl` is the compiler compiled by itself, and [`compile`] runs it,
//! which is how `al compile` works. `show.fnl` is the show program compiled
//! by the seed, and [`show`] runs it the same way. `driver.fnl` runs a
//! compiled compiler on an exported tree, and the `bootstrap` recipe in the
//! justfile runs `bootstrap.sh`, which imports the sources and checks that
//! the seed compiles the compiler to itself and the show program to
//! `show.fnl`, and that it gives the expected values for the example
//! programs in `examples.fnl`.
//!
//! `al compile` and `al show` live here rather than in al-lib because they
//! embed generated programs, and al-lib holds the store they read from:
//! al-cli depends on this crate, which depends on al-lib.

pub mod compile;
pub mod fennel;
pub mod show;
