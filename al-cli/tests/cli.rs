use std::process::Command;

fn al() -> Command {
    Command::new(env!("CARGO_BIN_EXE_al"))
}

fn al_with_db(db_path: &str) -> Command {
    let mut cmd = al();
    cmd.args(["--db", db_path]);
    cmd
}

#[test]
fn insert_literal_and_run() {
    let dir = tempfile::tempdir().unwrap();
    let db = dir.path().join("test.db");
    let db_path = db.to_str().unwrap();

    let output = al_with_db(db_path)
        .args(["insert-literal", "42"])
        .output()
        .unwrap();
    assert!(output.status.success());
    let id = String::from_utf8(output.stdout).unwrap().trim().to_string();
    assert_eq!(id, "1");

    let output = al_with_db(db_path).args(["compile", &id]).output().unwrap();
    assert!(output.status.success());
    assert_eq!(run_fennel(&output.stdout), "42");
}

#[test]
fn insert_operation_and_run() {
    let dir = tempfile::tempdir().unwrap();
    let db = dir.path().join("test.db");
    let db_path = db.to_str().unwrap();

    al_with_db(db_path)
        .args(["insert-literal", "3"])
        .output()
        .unwrap();
    al_with_db(db_path)
        .args(["insert-literal", "4"])
        .output()
        .unwrap();

    let output = al_with_db(db_path)
        .args(["insert-operation", "+", "1", "2"])
        .output()
        .unwrap();
    assert!(output.status.success());

    let output = al_with_db(db_path).args(["compile", "3"]).output().unwrap();
    assert!(output.status.success());
    assert_eq!(run_fennel(&output.stdout), "7");
}

#[test]
fn show_nested_expression() {
    let dir = tempfile::tempdir().unwrap();
    let db = dir.path().join("test.db");
    let db_path = db.to_str().unwrap();

    al_with_db(db_path)
        .args(["insert-literal", "2"])
        .output()
        .unwrap();
    al_with_db(db_path)
        .args(["insert-literal", "3"])
        .output()
        .unwrap();
    al_with_db(db_path)
        .args(["insert-operation", "*", "1", "2"])
        .output()
        .unwrap();
    al_with_db(db_path)
        .args(["insert-literal", "1"])
        .output()
        .unwrap();
    al_with_db(db_path)
        .args(["insert-operation", "+", "3", "4"])
        .output()
        .unwrap();

    let output = al_with_db(db_path).args(["show", "5"]).output().unwrap();
    assert!(output.status.success());
    assert_eq!(
        String::from_utf8(output.stdout).unwrap().trim(),
        "(+ (* 2 3) 1)"
    );
}

#[test]
fn insert_operation_wrong_arity_fails() {
    let dir = tempfile::tempdir().unwrap();
    let db = dir.path().join("test.db");
    let db_path = db.to_str().unwrap();

    al_with_db(db_path)
        .args(["insert-literal", "1"])
        .output()
        .unwrap();

    let output = al_with_db(db_path)
        .args(["insert-operation", "+", "1"])
        .output()
        .unwrap();
    assert!(!output.status.success());
}

#[test]
fn insert_bool_and_run() {
    let dir = tempfile::tempdir().unwrap();
    let db = dir.path().join("test.db");
    let db_path = db.to_str().unwrap();

    let output = al_with_db(db_path)
        .args(["insert-bool", "true"])
        .output()
        .unwrap();
    assert!(output.status.success());
    let id = String::from_utf8(output.stdout).unwrap().trim().to_string();
    assert_eq!(id, "1");

    let output = al_with_db(db_path).args(["compile", &id]).output().unwrap();
    assert!(output.status.success());
    assert_eq!(run_fennel(&output.stdout), "true");
}

#[test]
fn insert_if_and_run() {
    let dir = tempfile::tempdir().unwrap();
    let db = dir.path().join("test.db");
    let db_path = db.to_str().unwrap();

    // Build: (if (< 3 5) 42 0) => 42
    al_with_db(db_path)
        .args(["insert-literal", "3"])
        .output()
        .unwrap();
    al_with_db(db_path)
        .args(["insert-literal", "5"])
        .output()
        .unwrap();
    al_with_db(db_path)
        .args(["insert-operation", "<", "1", "2"])
        .output()
        .unwrap();
    al_with_db(db_path)
        .args(["insert-literal", "42"])
        .output()
        .unwrap();
    al_with_db(db_path)
        .args(["insert-literal", "0"])
        .output()
        .unwrap();
    al_with_db(db_path)
        .args(["insert-if", "3", "4", "5"])
        .output()
        .unwrap();

    let output = al_with_db(db_path).args(["compile", "6"]).output().unwrap();
    assert!(output.status.success());
    assert_eq!(run_fennel(&output.stdout), "42");

    let output = al_with_db(db_path).args(["show", "6"]).output().unwrap();
    assert!(output.status.success());
    assert_eq!(
        String::from_utf8(output.stdout).unwrap().trim(),
        "(if (< 3 5) 42 0)"
    );
}

#[test]
fn export_prints_loadable_fennel_table() {
    let dir = tempfile::tempdir().unwrap();
    let db = dir.path().join("test.db");
    let db_path = db.to_str().unwrap();

    for args in [
        vec!["insert-literal", "3"],
        vec!["insert-literal", "4"],
        vec!["insert-operation", "+", "1", "2"],
    ] {
        assert!(
            al_with_db(db_path)
                .args(args)
                .output()
                .unwrap()
                .status
                .success()
        );
    }

    let output = al_with_db(db_path).args(["export", "3"]).output().unwrap();
    assert!(output.status.success());
    let src = String::from_utf8(output.stdout).unwrap();
    assert!(src.contains(":kind :op :op \"+\""));

    let fennel = Command::new("fennel")
        .args([
            "-e",
            &format!("(let [t {}] (print (. t.children 2 :value)))", src.trim()),
        ])
        .output()
        .unwrap();
    assert!(
        fennel.status.success(),
        "{}",
        String::from_utf8_lossy(&fennel.stderr)
    );
    assert_eq!(String::from_utf8(fennel.stdout).unwrap().trim(), "4");
}

#[test]
fn compile_prints_fennel() {
    let dir = tempfile::tempdir().unwrap();
    let db = dir.path().join("test.db");
    let db_path = db.to_str().unwrap();

    let insert = |args: &[&str]| {
        let output = al_with_db(db_path).args(args).output().unwrap();
        assert!(output.status.success());
        String::from_utf8(output.stdout).unwrap().trim().to_string()
    };
    let a = insert(&["insert-literal", "7"]);
    let b = insert(&["insert-literal", "2"]);
    let op = insert(&["insert-operation", "/", &a, &b]);

    let output = al_with_db(db_path).args(["compile", &op]).output().unwrap();
    assert!(output.status.success());
    assert_eq!(String::from_utf8(output.stdout).unwrap().trim(), "(// 7 2)");
}

#[test]
fn eval_is_not_a_subcommand() {
    let dir = tempfile::tempdir().unwrap();
    let db = dir.path().join("test.db");

    let output = al_with_db(db.to_str().unwrap())
        .args(["eval", "1"])
        .output()
        .unwrap();
    assert!(!output.status.success());
    assert!(String::from_utf8_lossy(&output.stderr).contains("unrecognized subcommand"));
}

/// Runs compiled Fennel through `fennel --eval` and returns trimmed stdout.
fn run_fennel(source: &[u8]) -> String {
    let output = Command::new("fennel")
        .args(["--eval", std::str::from_utf8(source).unwrap()])
        .output()
        .unwrap();
    assert!(
        output.status.success(),
        "{}",
        String::from_utf8_lossy(&output.stderr)
    );
    String::from_utf8(output.stdout).unwrap().trim().to_string()
}

#[test]
fn negative_literals_compile_and_run() {
    let dir = tempfile::tempdir().unwrap();
    let db = dir.path().join("test.db");
    let db_path = db.to_str().unwrap();

    let insert = |args: &[&str]| {
        let output = al_with_db(db_path).args(args).output().unwrap();
        assert!(
            output.status.success(),
            "{}",
            String::from_utf8_lossy(&output.stderr)
        );
        String::from_utf8(output.stdout).unwrap().trim().to_string()
    };
    let a = insert(&["insert-literal", "-7"]);
    let b = insert(&["insert-literal", "2"]);
    let op = insert(&["insert-operation", "/", &a, &b]);

    let output = al_with_db(db_path).args(["compile", &op]).output().unwrap();
    assert!(output.status.success());
    let src = String::from_utf8(output.stdout).unwrap();

    let fennel = Command::new("fennel")
        .args(["-e", &format!("(print {})", src.trim())])
        .output()
        .unwrap();
    assert!(
        fennel.status.success(),
        "{}",
        String::from_utf8_lossy(&fennel.stderr)
    );
    assert_eq!(String::from_utf8(fennel.stdout).unwrap().trim(), "-4");
}
