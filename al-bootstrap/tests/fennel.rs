//! Runs the Fennel tests in tests/fennel (see run.fnl there), so that
//! `cargo test` covers them while Rust is still around.

use std::process::Command;

const DIR: &str = env!("CARGO_MANIFEST_DIR");

#[test]
fn the_fennel_tests_pass() {
    let tests: Vec<String> = ["store", "insert", "edit"]
        .iter()
        .map(|name| format!("{DIR}/tests/fennel/{name}.fnl"))
        .collect();
    let output = Command::new("fennel")
        .arg("--add-fennel-path")
        .arg(format!("{DIR}/?.fnl"))
        .arg(format!("{DIR}/tests/fennel/run.fnl"))
        .args(&tests)
        .output()
        .expect("fennel must be on PATH (provided by the dev shell)");
    assert!(
        output.status.success(),
        "{}{}",
        String::from_utf8_lossy(&output.stdout),
        String::from_utf8_lossy(&output.stderr)
    );
}
