//! `al show`, which runs the show program under `fennel`: it works from any
//! directory and says so when `fennel` is missing. tests/cli.rs and
//! al-bootstrap/tests/show.rs check the text it prints.

use std::path::Path;
use std::process::{Command, Output};

/// Runs `al --db test.db args...` in `dir`.
fn al_in(dir: &Path, args: &[&str]) -> Output {
    Command::new(env!("CARGO_BIN_EXE_al"))
        .current_dir(dir)
        .args(["--db", "test.db"])
        .args(args)
        .output()
        .unwrap()
}

fn stdout(output: &Output) -> String {
    assert!(
        output.status.success(),
        "{}",
        String::from_utf8_lossy(&output.stderr)
    );
    String::from_utf8(output.stdout.clone()).unwrap()
}

#[test]
fn show_works_outside_the_repo() {
    // The show program is in the binary, so nothing is read relative to
    // the working directory.
    let dir = tempfile::tempdir().unwrap();
    let one = stdout(&al_in(dir.path(), &["insert-literal", "1"]));
    let two = stdout(&al_in(dir.path(), &["insert-literal", "2"]));
    let sum = stdout(&al_in(
        dir.path(),
        &["insert-operation", "+", one.trim(), two.trim()],
    ));
    assert_eq!(
        stdout(&al_in(dir.path(), &["show", sum.trim()])),
        "(+ 1 2)\n"
    );
}

#[test]
fn show_without_fennel_says_it_is_required() {
    let dir = tempfile::tempdir().unwrap();
    let id = stdout(&al_in(dir.path(), &["insert-literal", "5"]));
    // An empty PATH, so `fennel` can't be found.
    let output = Command::new(env!("CARGO_BIN_EXE_al"))
        .current_dir(dir.path())
        .args(["--db", "test.db", "show", id.trim()])
        .env("PATH", dir.path())
        .output()
        .unwrap();
    assert!(!output.status.success());
    let err = String::from_utf8_lossy(&output.stderr);
    assert!(
        err.contains("`fennel` is required to show, and it isn't on PATH"),
        "{err}"
    );
}
