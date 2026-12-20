//! The commands that run Al programs compiled to Fennel: `al compile`, `al
//! show`, `al import`'s checks, `al export`, and `al tree` and `al path`.
//!
//! The programs' source is in `programs/`, each kept in the form `al export`
//! prints and edited through the store (see `programs/README.md`).
//! `seed.fnl` is the compiler compiled by itself, and [`compile`] runs it.
//! `show.fnl`, `check.fnl`, `export.fnl`, and `outline.fnl` are the other
//! programs compiled by the seed, and [`show`], [`check`], [`export`], and
//! [`outline`] run them the same way, on a tree the store loads. `driver.fnl`
//! runs a compiled program on a tree file, and the `bootstrap` recipe in the
//! justfile runs `bootstrap.sh`, which imports the sources and checks that the
//! seed compiles the compiler to itself and the other programs to their
//! checked-in Fennel, that it gives the expected values for the example
//! programs in `examples.fnl`, and that the checker accepts every program.
//!
//! The CLI (`bin/al`) runs these programs itself now, through the store
//! program; [`compile`], [`show`], [`export`], and [`outline`] remain as the
//! harness for the program tests, which build trees through al-lib, until
//! those tests move to Fennel. [`check`] is still what `al-rust import`
//! runs.
//!
//! They live here rather than in al-lib because they embed generated
//! programs, and al-lib holds the store they read from: al-cli depends on
//! this crate, which depends on al-lib.

pub mod check;
pub mod compile;
pub mod export;
pub mod fennel;
pub mod outline;
pub mod show;
