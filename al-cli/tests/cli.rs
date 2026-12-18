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

/// Runs one `al` command that must succeed, returning trimmed stdout (for
/// insert commands, the new entity ID).
fn al_ok(db_path: &str, args: &[&str]) -> String {
    let output = al_with_db(db_path).args(args).output().unwrap();
    assert!(
        output.status.success(),
        "al {args:?}: {}",
        String::from_utf8_lossy(&output.stderr)
    );
    String::from_utf8(output.stdout).unwrap().trim().to_string()
}

/// Inserts `(let [fact (fn [n] (if (< n 2) 1 (* n (fact (- n 1)))))] (fact 10))`
/// and returns the let's ID.
fn insert_factorial_program(db: &str) -> String {
    let n = al_ok(db, &["insert-variable", "n"]);
    let two = al_ok(db, &["insert-literal", "2"]);
    let small = al_ok(db, &["insert-operation", "<", &n, &two]);
    let one = al_ok(db, &["insert-literal", "1"]);
    let n_minus_1 = al_ok(db, &["insert-operation", "-", &n, &one]);
    let fact = al_ok(db, &["insert-variable", "fact"]);
    let rec = al_ok(db, &["insert-call", &fact, &n_minus_1]);
    let product = al_ok(db, &["insert-operation", "*", &n, &rec]);
    let body = al_ok(db, &["insert-if", &small, &one, &product]);
    let f = al_ok(db, &["insert-function", "n", "--body", &body]);
    let ten = al_ok(db, &["insert-literal", "10"]);
    let call = al_ok(db, &["insert-call", &fact, &ten]);
    al_ok(db, &["insert-let", &format!("fact={f}"), "--body", &call])
}

#[test]
fn recursive_factorial_built_with_cli() {
    let dir = tempfile::tempdir().unwrap();
    let db = dir.path().join("test.db");
    let db = db.to_str().unwrap();

    let id = insert_factorial_program(db);

    assert_eq!(
        al_ok(db, &["show", &id]),
        "(let [fact (fn [n] (if (< n 2) 1 (* n (fact (- n 1)))))] (fact 10))"
    );
    let src = al_ok(db, &["compile", &id]);
    assert_eq!(run_fennel(src.as_bytes()), "3628800");
}

#[test]
fn function_passed_as_argument() {
    // (let [twice (fn [f x] (f (f x))) inc (fn [n] (+ n 1))] (twice inc 5))
    let dir = tempfile::tempdir().unwrap();
    let db = dir.path().join("test.db");
    let db = db.to_str().unwrap();

    let f = al_ok(db, &["insert-variable", "f"]);
    let x = al_ok(db, &["insert-variable", "x"]);
    let inner = al_ok(db, &["insert-call", &f, &x]);
    let outer = al_ok(db, &["insert-call", &f, &inner]);
    let twice = al_ok(db, &["insert-function", "f", "x", "--body", &outer]);
    let n = al_ok(db, &["insert-variable", "n"]);
    let one = al_ok(db, &["insert-literal", "1"]);
    let plus = al_ok(db, &["insert-operation", "+", &n, &one]);
    let inc = al_ok(db, &["insert-function", "n", "--body", &plus]);
    let twice_ref = al_ok(db, &["insert-variable", "twice"]);
    let inc_ref = al_ok(db, &["insert-variable", "inc"]);
    let five = al_ok(db, &["insert-literal", "5"]);
    let call = al_ok(db, &["insert-call", &twice_ref, &inc_ref, &five]);
    let id = al_ok(
        db,
        &[
            "insert-let",
            &format!("twice={twice}"),
            &format!("inc={inc}"),
            "--body",
            &call,
        ],
    );

    assert_eq!(
        al_ok(db, &["show", &id]),
        "(let [twice (fn [f x] (f (f x))) inc (fn [n] (+ n 1))] (twice inc 5))"
    );
    let src = al_ok(db, &["compile", &id]);
    assert_eq!(run_fennel(src.as_bytes()), "7");
}

#[test]
fn let_name_used_twice() {
    // (let [x (+ 2 3)] (* x x)) => 25
    let dir = tempfile::tempdir().unwrap();
    let db = dir.path().join("test.db");
    let db = db.to_str().unwrap();

    let two = al_ok(db, &["insert-literal", "2"]);
    let three = al_ok(db, &["insert-literal", "3"]);
    let value = al_ok(db, &["insert-operation", "+", &two, &three]);
    let x1 = al_ok(db, &["insert-variable", "x"]);
    let x2 = al_ok(db, &["insert-variable", "x"]);
    let square = al_ok(db, &["insert-operation", "*", &x1, &x2]);
    let id = al_ok(
        db,
        &["insert-let", &format!("x={value}"), "--body", &square],
    );

    assert_eq!(al_ok(db, &["show", &id]), "(let [x (+ 2 3)] (* x x))");
    let src = al_ok(db, &["compile", &id]);
    assert_eq!(run_fennel(src.as_bytes()), "25");
}

#[test]
fn export_function_kinds_loads_in_fennel() {
    let dir = tempfile::tempdir().unwrap();
    let db = dir.path().join("test.db");
    let db = db.to_str().unwrap();

    let id = insert_factorial_program(db);
    let src = al_ok(db, &["export", &id]);

    // let -> names and values; fn -> params and body; call -> callee and
    // args; var -> name.
    let expr = "(let [fact (. t.children 1)
                      call (. t.children 2)]
                  (print t.kind (. t.names 1) (length t.children)
                         fact.kind (. fact.params 1) (. fact.children 1 :kind)
                         call.kind (. call.children 1 :kind) (. call.children 1 :name)
                         (. call.children 2 :value)))";
    let fennel = Command::new("fennel")
        .args(["-e", &format!("(let [t {src}] {expr})")])
        .output()
        .unwrap();
    assert!(
        fennel.status.success(),
        "{}",
        String::from_utf8_lossy(&fennel.stderr)
    );
    assert_eq!(
        String::from_utf8(fennel.stdout).unwrap().trim(),
        "let\tfact\t2\tfn\tn\tif\tcall\tvar\tfact\t10"
    );
}

#[test]
fn insert_function_kinds_reject_bad_input() {
    let dir = tempfile::tempdir().unwrap();
    let db = dir.path().join("test.db");
    let db = db.to_str().unwrap();

    let one = al_ok(db, &["insert-literal", "1"]);
    for args in [
        vec!["insert-variable", "Bad_Name"],
        vec!["insert-variable", "fn"],
        vec!["insert-function", "x", "x", "--body", &one],
        vec!["insert-function", "x"],
        vec!["insert-call", "999"],
        vec!["insert-let", "--body", &one],
        vec!["insert-let", "x", "--body", &one],
        vec!["insert-let", "x=999", "--body", &one],
    ] {
        let output = al_with_db(db).args(&args).output().unwrap();
        assert!(!output.status.success(), "al {args:?} should fail");
    }
}

#[test]
fn string_concatenation_built_with_cli() {
    let dir = tempfile::tempdir().unwrap();
    let db = dir.path().join("test.db");
    let db = db.to_str().unwrap();

    let hello = al_ok(db, &["insert-string", "hello"]);
    let sep = al_ok(db, &["insert-string", ", "]);
    let world = al_ok(db, &["insert-string", "world"]);
    let left = al_ok(db, &["insert-string-operation", "..", &hello, &sep]);
    let all = al_ok(db, &["insert-string-operation", "..", &left, &world]);

    assert_eq!(
        al_ok(db, &["show", &all]),
        r#"(.. (.. "hello" ", ") "world")"#
    );
    let src = al_ok(db, &["compile", &all]);
    assert_eq!(run_fennel(src.as_bytes()), "hello, world");
}

#[test]
fn string_equality_and_int_to_string_via_cli() {
    let dir = tempfile::tempdir().unwrap();
    let db = dir.path().join("test.db");
    let db = db.to_str().unwrap();

    let seven = al_ok(db, &["insert-literal", "-7"]);
    let text = al_ok(db, &["insert-string-operation", "int->string", &seven]);
    let expected = al_ok(db, &["insert-string", "-7"]);
    let eq = al_ok(db, &["insert-operation", "==", &text, &expected]);
    let other = al_ok(db, &["insert-string", "7"]);
    let ne = al_ok(db, &["insert-operation", "==", &text, &other]);

    // A leading hyphen is a value, not a flag.
    assert_eq!(al_ok(db, &["show", &expected]), r#""-7""#);
    assert_eq!(run_fennel(al_ok(db, &["compile", &eq]).as_bytes()), "true");
    assert_eq!(run_fennel(al_ok(db, &["compile", &ne]).as_bytes()), "false");
}

#[test]
fn awkward_strings_round_trip_through_compile_and_export() {
    let dir = tempfile::tempdir().unwrap();
    let db = dir.path().join("test.db");
    let db = db.to_str().unwrap();

    let value = "say \"hi\"\\ \\n\nnext\tline";
    let id = al_ok(db, &["insert-string", value]);

    // compile: the program evaluates to the original string.
    let src = al_ok(db, &["compile", &id]);
    assert_eq!(src, r#""say \"hi\"\\ \\n\nnext\009line""#);
    let bytes_src = format!("(table.concat [(string.byte {src} 1 -1)] \",\")");
    let expected: Vec<String> = value.bytes().map(|b| b.to_string()).collect();
    assert_eq!(run_fennel(bytes_src.as_bytes()), expected.join(","));

    // export: :value is the original string.
    let table = al_ok(db, &["export", &id]);
    assert_eq!(
        table,
        r#"{:kind :str :value "say \"hi\"\\ \\n\nnext\009line"}"#
    );
    let loaded = format!("(let [t {table}] (table.concat [(string.byte t.value 1 -1)] \",\"))");
    assert_eq!(run_fennel(loaded.as_bytes()), expected.join(","));
}

#[test]
fn string_operations_reject_bad_input() {
    let dir = tempfile::tempdir().unwrap();
    let db = dir.path().join("test.db");
    let db = db.to_str().unwrap();

    let s = al_ok(db, &["insert-string", "a"]);
    for args in [
        vec!["insert-string-operation", "..", &s],
        vec!["insert-string-operation", "int->string", &s, &s],
        vec!["insert-string-operation", "upcase", &s],
        vec!["insert-string-operation", "..", &s, "999"],
    ] {
        let output = al_with_db(db).args(&args).output().unwrap();
        assert!(!output.status.success(), "al {args:?} should fail");
    }
}
