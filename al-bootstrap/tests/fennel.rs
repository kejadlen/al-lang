//! Runs the Fennel tests in tests/fennel (see run.fnl there), one file per
//! test so that `cargo test` runs them in parallel, while Rust is still
//! around.

use std::process::Command;

const DIR: &str = env!("CARGO_MANIFEST_DIR");

fn run(name: &str) {
    let output = Command::new("fennel")
        .arg("--add-fennel-path")
        .arg(format!("{DIR}/?.fnl"))
        .arg(format!("{DIR}/tests/fennel/run.fnl"))
        .arg(format!("{DIR}/tests/fennel/{name}.fnl"))
        .output()
        .expect("fennel must be on PATH (provided by the dev shell)");
    assert!(
        output.status.success(),
        "{}{}",
        String::from_utf8_lossy(&output.stdout),
        String::from_utf8_lossy(&output.stderr)
    );
}

#[test]
fn store() {
    run("store");
}

#[test]
fn insert() {
    run("insert");
}

#[test]
fn edit() {
    run("edit");
}

#[test]
fn cli() {
    run("cli");
}

#[test]
fn cli_edit() {
    run("cli-edit");
}

#[test]
fn cli_forms() {
    run("cli-forms");
}

#[test]
fn cli_programs() {
    run("cli-programs");
}

#[test]
fn cli_guide() {
    run("cli-guide");
}
