//! `al show`, which runs the show program under `fennel`: it works from any
//! directory and says so when `fennel` is missing. tests/cli.rs and
//! al-bootstrap/tests/show.rs check the text it prints.

use std::path::Path;
use std::process::{Command, Output};

/// The `al` command, the Al CLI, and the Rust binary it hands the commands
/// it doesn't handle yet to.
const AL: &str = concat!(env!("CARGO_MANIFEST_DIR"), "/../bin/al");
const AL_RUST: &str = env!("CARGO_BIN_EXE_al-rust");

/// Runs `al --db test.db args...` in `dir`.
fn al_in(dir: &Path, args: &[&str]) -> Output {
    Command::new(AL)
        .env("AL_RUST", AL_RUST)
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
        &["insert-op", "+", one.trim(), two.trim()],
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
    // A PATH without `fennel`.
    let output = Command::new(AL)
        .env("AL_RUST", AL_RUST)
        .current_dir(dir.path())
        .args(["--db", "test.db", "show", id.trim()])
        .env("PATH", path_without_fennel(dir.path()))
        .output()
        .unwrap();
    assert!(!output.status.success());
    let err = String::from_utf8_lossy(&output.stderr);
    assert!(
        err.contains("`fennel` is required to run al, and it isn't on PATH"),
        "{err}"
    );
}

/// A directory for PATH with the tools `bin/al` needs to start (bash,
/// readlink, and dirname) but not `fennel`.
fn path_without_fennel(dir: &std::path::Path) -> std::path::PathBuf {
    let bin = dir.join("no-fennel");
    std::fs::create_dir(&bin).unwrap();
    for tool in ["bash", "readlink", "dirname"] {
        let found = std::env::split_paths(&std::env::var_os("PATH").unwrap())
            .map(|d| d.join(tool))
            .find(|p| p.is_file())
            .unwrap_or_else(|| panic!("{tool} on PATH"));
        std::os::unix::fs::symlink(found, bin.join(tool)).unwrap();
    }
    bin
}
