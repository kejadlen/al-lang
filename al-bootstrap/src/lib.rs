//! `al compile`, `al show`, and `al import`'s checker, which run Al programs
//! compiled to Fennel.
//!
//! The programs' source is in `programs/`: `compiler.al.fnl` is the compiler,
//! `show.al.fnl` the show program, and `check.al.fnl` the checker, each kept
//! in the form `al export` prints and edited through the store (see
//! `programs/README.md`). `seed.fnl` is the compiler compiled by itself, and
//! [`compile`] runs it, which is how `al compile` works. `show.fnl` and
//! `check.fnl` are the show program and the checker compiled by the seed,
//! and [`show`] and [`check`] run them the same way. `driver.fnl` runs a
//! compiled program on an exported tree, and the `bootstrap` recipe in the
//! justfile runs `bootstrap.sh`, which imports the sources and checks that
//! the seed compiles the compiler to itself and the other programs to their
//! checked-in Fennel, that it gives the expected values for the example
//! programs in `examples.fnl`, and that the checker accepts every program.
//!
//! They live here rather than in al-lib because they embed generated
//! programs, and al-lib holds the store they read from: al-cli depends on
//! this crate, which depends on al-lib.

pub mod check;
pub mod compile;
pub mod fennel;
pub mod show;
