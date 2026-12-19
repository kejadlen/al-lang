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
fn insert_op_and_run() {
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
        .args(["insert-op", "+", "1", "2"])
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
        .args(["insert-op", "*", "1", "2"])
        .output()
        .unwrap();
    al_with_db(db_path)
        .args(["insert-literal", "1"])
        .output()
        .unwrap();
    al_with_db(db_path)
        .args(["insert-op", "+", "3", "4"])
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
fn insert_op_wrong_arity_fails() {
    let dir = tempfile::tempdir().unwrap();
    let db = dir.path().join("test.db");
    let db_path = db.to_str().unwrap();

    al_with_db(db_path)
        .args(["insert-literal", "1"])
        .output()
        .unwrap();

    let output = al_with_db(db_path)
        .args(["insert-op", "+", "1"])
        .output()
        .unwrap();
    assert!(!output.status.success());
    assert!(
        String::from_utf8_lossy(&output.stderr)
            .contains("wrong arity: `+` takes at least 2 operands, got 1")
    );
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
        .args(["insert-op", "<", "1", "2"])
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
        vec!["insert-op", "+", "1", "2"],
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
    assert!(src.contains(":kind \"+\" :children"));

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
    let op = insert(&["insert-op", "//", &a, &b]);

    let output = al_with_db(db_path).args(["compile", &op]).output().unwrap();
    assert!(output.status.success());
    assert_eq!(String::from_utf8(output.stdout).unwrap().trim(), "(// 7 2)");
}

#[test]
fn compile_works_outside_the_repo() {
    // The seed is in the binary, so nothing is read relative to the
    // working directory.
    let dir = tempfile::tempdir().unwrap();
    let output = Command::new(env!("CARGO_BIN_EXE_al"))
        .current_dir(dir.path())
        .args(["--db", "test.db", "insert-literal", "5"])
        .output()
        .unwrap();
    assert!(output.status.success());
    let id = String::from_utf8(output.stdout).unwrap().trim().to_string();
    let output = Command::new(env!("CARGO_BIN_EXE_al"))
        .current_dir(dir.path())
        .args(["--db", "test.db", "compile", &id])
        .output()
        .unwrap();
    assert!(
        output.status.success(),
        "{}",
        String::from_utf8_lossy(&output.stderr)
    );
    assert_eq!(String::from_utf8(output.stdout).unwrap(), "5\n");
}

#[test]
fn compile_without_fennel_says_it_is_required() {
    let dir = tempfile::tempdir().unwrap();
    let db = dir.path().join("test.db");
    let db_path = db.to_str().unwrap();
    let id = al_ok(db_path, &["insert-literal", "5"]);
    // An empty PATH, so `fennel` can't be found.
    let output = al_with_db(db_path)
        .args(["compile", &id])
        .env("PATH", dir.path())
        .output()
        .unwrap();
    assert!(!output.status.success());
    let err = String::from_utf8_lossy(&output.stderr);
    assert!(
        err.contains("`fennel` is required to compile, and it isn't on PATH"),
        "{err}"
    );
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
    let op = insert(&["insert-op", "//", &a, &b]);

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

/// Inserts `(let [fact (fn fact [n] (if (< n 2) 1 (* n (fact (- n 1)))))] (fact 10))`
/// and returns the let's ID.
fn insert_factorial_program(db: &str) -> String {
    let n = al_ok(db, &["insert-sym", "n"]);
    let two = al_ok(db, &["insert-literal", "2"]);
    let small = al_ok(db, &["insert-op", "<", &n, &two]);
    let one = al_ok(db, &["insert-literal", "1"]);
    let n_minus_1 = al_ok(db, &["insert-op", "-", &n, &one]);
    let fact = al_ok(db, &["insert-sym", "fact"]);
    let rec = al_ok(db, &["insert-call", &fact, &n_minus_1]);
    let product = al_ok(db, &["insert-op", "*", &n, &rec]);
    let body = al_ok(db, &["insert-if", &small, &one, &product]);
    let f = al_ok(
        db,
        &["insert-fennel-fn", "--name", "fact", "n", "--body", &body],
    );
    let ten = al_ok(db, &["insert-literal", "10"]);
    let call = al_ok(db, &["insert-call", &fact, &ten]);
    al_ok(
        db,
        &["insert-fennel-let", &format!("fact={f}"), "--body", &call],
    )
}

#[test]
fn recursive_factorial_built_with_cli() {
    let dir = tempfile::tempdir().unwrap();
    let db = dir.path().join("test.db");
    let db = db.to_str().unwrap();

    let id = insert_factorial_program(db);

    assert_eq!(
        al_ok(db, &["show", &id]),
        "(let [fact (fn fact [n] (if (< n 2) 1 (* n (fact (- n 1)))))] (fact 10))"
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

    let f = al_ok(db, &["insert-sym", "f"]);
    let x = al_ok(db, &["insert-sym", "x"]);
    let inner = al_ok(db, &["insert-call", &f, &x]);
    let outer = al_ok(db, &["insert-call", &f, &inner]);
    let twice = al_ok(db, &["insert-fennel-fn", "f", "x", "--body", &outer]);
    let n = al_ok(db, &["insert-sym", "n"]);
    let one = al_ok(db, &["insert-literal", "1"]);
    let plus = al_ok(db, &["insert-op", "+", &n, &one]);
    let inc = al_ok(db, &["insert-fennel-fn", "n", "--body", &plus]);
    let twice_ref = al_ok(db, &["insert-sym", "twice"]);
    let inc_ref = al_ok(db, &["insert-sym", "inc"]);
    let five = al_ok(db, &["insert-literal", "5"]);
    let call = al_ok(db, &["insert-call", &twice_ref, &inc_ref, &five]);
    let id = al_ok(
        db,
        &[
            "insert-fennel-let",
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
    let value = al_ok(db, &["insert-op", "+", &two, &three]);
    let x1 = al_ok(db, &["insert-sym", "x"]);
    let x2 = al_ok(db, &["insert-sym", "x"]);
    let square = al_ok(db, &["insert-op", "*", &x1, &x2]);
    let id = al_ok(
        db,
        &[
            "insert-fennel-let",
            &format!("x={value}"),
            "--body",
            &square,
        ],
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

    // fennel-let -> names, values, and body; fennel-fn -> name, params, and
    // body; call -> callee and args; sym -> name.
    let expr = "(let [fact (. t.children 1)
                      call (. t.children 2)]
                  (print t.kind (. t.names 1) (length t.children)
                         fact.kind fact.name (. fact.params 1) (. fact.children 1 :kind)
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
        "fennel-let\tfact\t2\tfennel-fn\tfact\tn\tif\tcall\tsym\tfact\t10"
    );
}

#[test]
fn insert_function_kinds_reject_bad_input() {
    let dir = tempfile::tempdir().unwrap();
    let db = dir.path().join("test.db");
    let db = db.to_str().unwrap();

    let one = al_ok(db, &["insert-literal", "1"]);
    for args in [
        vec!["insert-sym", "2x"],
        vec!["insert-sym", "fn"],
        vec!["insert-fennel-fn", "x", "x", "--body", &one],
        vec!["insert-fennel-fn", "x"],
        vec!["insert-call", "999"],
        vec!["insert-fennel-let", "--body", &one],
        vec!["insert-fennel-let", "x", "--body", &one],
        vec!["insert-fennel-let", "x=999", "--body", &one],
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
    let left = al_ok(db, &["insert-op", "..", &hello, &sep]);
    let all = al_ok(db, &["insert-op", "..", &left, &world]);

    assert_eq!(
        al_ok(db, &["show", &all]),
        r#"(.. (.. "hello" ", ") "world")"#
    );
    let src = al_ok(db, &["compile", &all]);
    assert_eq!(run_fennel(src.as_bytes()), "hello, world");
}

#[test]
fn string_equality_and_tostring_via_cli() {
    let dir = tempfile::tempdir().unwrap();
    let db = dir.path().join("test.db");
    let db = db.to_str().unwrap();

    let seven = al_ok(db, &["insert-literal", "-7"]);
    let tostring = al_ok(db, &["insert-sym", "tostring"]);
    let text = al_ok(db, &["insert-call", &tostring, &seven]);
    let expected = al_ok(db, &["insert-string", "-7"]);
    let eq = al_ok(db, &["insert-op", "=", &text, &expected]);
    let other = al_ok(db, &["insert-string", "7"]);
    let ne = al_ok(db, &["insert-op", "=", &text, &other]);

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
fn string_operators_reject_bad_input() {
    let dir = tempfile::tempdir().unwrap();
    let db = dir.path().join("test.db");
    let db = db.to_str().unwrap();

    let s = al_ok(db, &["insert-string", "a"]);
    for args in [
        vec!["insert-op", "..", &s],
        vec!["insert-op", "length", &s, &s],
        vec!["insert-op", "upcase", &s],
        vec!["insert-op", "..", &s, "999"],
    ] {
        let output = al_with_db(db).args(&args).output().unwrap();
        assert!(!output.status.success(), "al {args:?} should fail");
    }
}

#[test]
fn list_build_index_and_length() {
    let dir = tempfile::tempdir().unwrap();
    let db = dir.path().join("test.db");
    let db = db.to_str().unwrap();

    let ten = al_ok(db, &["insert-literal", "10"]);
    let twenty = al_ok(db, &["insert-literal", "20"]);
    let thirty = al_ok(db, &["insert-literal", "30"]);
    let list = al_ok(db, &["insert-list", &ten, &twenty]);
    assert_eq!(al_ok(db, &["show", &list]), "[10 20]");

    // Read an element: (. [10 20] 2)
    let two = al_ok(db, &["insert-literal", "2"]);
    let index = al_ok(db, &["insert-dot", &list, &two]);
    assert_eq!(al_ok(db, &["show", &index]), "(. [10 20] 2)");
    assert_eq!(run_fennel(al_ok(db, &["compile", &index]).as_bytes()), "20");

    // Length: (# [10 20])
    let length = al_ok(db, &["insert-length", &list]);
    assert_eq!(run_fennel(al_ok(db, &["compile", &length]).as_bytes()), "2");

    // Read through a nested list with two keys: (. [[10 20] [30]] 2 1),
    // and the outer length.
    let tail = al_ok(db, &["insert-list", &thirty]);
    let nested = al_ok(db, &["insert-list", &list, &tail]);
    let one = al_ok(db, &["insert-literal", "1"]);
    let last = al_ok(db, &["insert-dot", &nested, &two, &one]);
    assert_eq!(al_ok(db, &["show", &last]), "(. [[10 20] [30]] 2 1)");
    assert_eq!(run_fennel(al_ok(db, &["compile", &last]).as_bytes()), "30");
    let outer_length = al_ok(db, &["insert-length", &nested]);
    assert_eq!(
        run_fennel(al_ok(db, &["compile", &outer_length]).as_bytes()),
        "2"
    );

    // An empty list.
    let empty = al_ok(db, &["insert-list"]);
    let empty_length = al_ok(db, &["insert-length", &empty]);
    assert_eq!(
        run_fennel(al_ok(db, &["compile", &empty_length]).as_bytes()),
        "0"
    );
}

#[test]
fn list_walked_by_recursion_over_indices() {
    // (let [sum (fn sum [l i] (if (> i (# l)) 0 (+ (. l i) (sum l (+ i 1)))))]
    //   (sum [1 2 3 4] 1)) => 10
    let dir = tempfile::tempdir().unwrap();
    let db = dir.path().join("test.db");
    let db = db.to_str().unwrap();

    let l = al_ok(db, &["insert-sym", "l"]);
    let i = al_ok(db, &["insert-sym", "i"]);
    let len = al_ok(db, &["insert-length", &l]);
    let done = al_ok(db, &["insert-op", ">", &i, &len]);
    let zero = al_ok(db, &["insert-literal", "0"]);
    let element = al_ok(db, &["insert-dot", &l, &i]);
    let one = al_ok(db, &["insert-literal", "1"]);
    let next = al_ok(db, &["insert-op", "+", &i, &one]);
    let sum_var = al_ok(db, &["insert-sym", "sum"]);
    let rest = al_ok(db, &["insert-call", &sum_var, &l, &next]);
    let total = al_ok(db, &["insert-op", "+", &element, &rest]);
    let body = al_ok(db, &["insert-if", &done, &zero, &total]);
    let sum = al_ok(
        db,
        &[
            "insert-fennel-fn",
            "--name",
            "sum",
            "l",
            "i",
            "--body",
            &body,
        ],
    );
    let elements: Vec<String> = ["1", "2", "3", "4"]
        .iter()
        .map(|v| al_ok(db, &["insert-literal", v]))
        .collect();
    let mut args = vec!["insert-list"];
    args.extend(elements.iter().map(String::as_str));
    let list = al_ok(db, &args);
    let start = al_ok(db, &["insert-literal", "1"]);
    let call_sum = al_ok(db, &["insert-sym", "sum"]);
    let call = al_ok(db, &["insert-call", &call_sum, &list, &start]);
    let program = al_ok(
        db,
        &["insert-fennel-let", &format!("sum={sum}"), "--body", &call],
    );

    let src = al_ok(db, &["compile", &program]);
    assert_eq!(run_fennel(src.as_bytes()), "10");
}

#[test]
fn field_reads_kind_from_exported_table() {
    // (fn [t] (. t "kind")) applied to the table `al export` prints.
    let dir = tempfile::tempdir().unwrap();
    let db = dir.path().join("test.db");
    let db = db.to_str().unwrap();

    // The tree to export: (let [fact ...] (fact 10)).
    let tree = insert_factorial_program(db);
    let exported = al_ok(db, &["export", &tree]);

    let t = al_ok(db, &["insert-sym", "t"]);
    let kind_key = al_ok(db, &["insert-string", "kind"]);
    let kind = al_ok(db, &["insert-dot", &t, &kind_key]);
    let reader = al_ok(db, &["insert-fennel-fn", "t", "--body", &kind]);
    assert_eq!(al_ok(db, &["show", &reader]), r#"(fn [t] (. t "kind"))"#);
    let compiled = al_ok(db, &["compile", &reader]);
    assert_eq!(
        run_fennel(format!("({compiled} {exported})").as_bytes()),
        "fennel-let"
    );

    // Chain: the first child's :kind, with children indexed from 1, as
    // (. t "children" 1 "kind").
    let children_key = al_ok(db, &["insert-string", "children"]);
    let one = al_ok(db, &["insert-literal", "1"]);
    let first_kind = al_ok(db, &["insert-dot", &t, &children_key, &one, &kind_key]);
    let reader = al_ok(db, &["insert-fennel-fn", "t", "--body", &first_kind]);
    let compiled = al_ok(db, &["compile", &reader]);
    assert_eq!(
        run_fennel(format!("({compiled} {exported})").as_bytes()),
        "fennel-fn"
    );
}

#[test]
fn insert_list_kinds_reject_bad_input() {
    let dir = tempfile::tempdir().unwrap();
    let db = dir.path().join("test.db");
    let db = db.to_str().unwrap();

    let one = al_ok(db, &["insert-literal", "1"]);
    for args in [
        vec!["insert-list", "999"],
        vec!["insert-dot", &one],
        vec!["insert-dot", "999", &one],
        vec!["insert-length", "999"],
        vec!["insert-table", "kind=999"],
        vec!["insert-table", "kind"],
    ] {
        let output = al_with_db(db).args(&args).output().unwrap();
        assert!(!output.status.success(), "al {args:?} should fail");
    }
}

#[test]
fn removed_insert_commands_name_their_replacement() {
    let dir = tempfile::tempdir().unwrap();
    let db = dir.path().join("test.db");
    let db = db.to_str().unwrap();

    for (command, args, replacement) in [
        (
            "insert-operation",
            &["==", "1", "2"][..],
            "use insert-op, which takes Fennel's operators: = and not= for == and !=, and // for Al's flooring /",
        ),
        (
            "insert-function",
            &["n", "--body", "1"][..],
            "use insert-fennel-fn",
        ),
        (
            "insert-variable",
            &["x"][..],
            "a reference is now a symbol, so use insert-sym",
        ),
        (
            "insert-let",
            &["x=1", "--body", "1"][..],
            "use insert-fennel-let, whose bindings are sequential",
        ),
        (
            "insert-string-operation",
            &["int->string", "1"][..],
            "a call to tostring (insert-sym tostring, then insert-call) for int->string",
        ),
        ("insert-index", &["1", "2"][..], "use insert-dot LIST INDEX"),
        (
            "insert-concat",
            &["1", "2"][..],
            "Fennel has no ++, so build the new list with insert-each and a call to table.insert",
        ),
        (
            "insert-field",
            &["1", "kind"][..],
            "use insert-dot TABLE KEY, with KEY an insert-string of the field's name",
        ),
    ] {
        let output = al_with_db(db).arg(command).args(args).output().unwrap();
        assert_eq!(output.status.code(), Some(2), "{command}");
        let err = String::from_utf8_lossy(&output.stderr);
        assert!(
            err.starts_with(&format!(
                "error: `{command}` is gone, along with Al's old node kinds: "
            )),
            "{command}: {err}"
        );
        assert!(err.contains(replacement), "{command}: {err}");
    }
    // The commands are refused before the database is opened.
    assert!(!dir.path().join("test.db").exists());

    // Any other unknown command gets clap's usual error.
    let output = al_with_db(db).arg("insert-bogus").output().unwrap();
    assert!(String::from_utf8_lossy(&output.stderr).contains("unrecognized subcommand"));
}

#[test]
fn help_lists_no_old_insert_command() {
    let output = al().arg("--help").output().unwrap();
    assert!(output.status.success());
    let help = String::from_utf8(output.stdout).unwrap();
    for command in [
        "insert-operation",
        "insert-function",
        "insert-variable",
        "insert-let",
        "insert-string-operation",
        "insert-index",
        "insert-concat",
        "insert-field",
    ] {
        assert!(
            !help.contains(&format!("  {command} ")),
            "{command}:\n{help}"
        );
    }
    assert!(help.contains("  insert-fennel-let "), "{help}");
}

#[test]
fn strings_and_lists_in_one_program() {
    // (let [join (fn join [l i] (if (> i (# l)) "" (.. (. l i) (join l (+ i 1)))))]
    //   (join ["a\"" ", " (tostring 3)] 1))
    let dir = tempfile::tempdir().unwrap();
    let db = dir.path().join("test.db");
    let db = db.to_str().unwrap();

    let l = al_ok(db, &["insert-sym", "l"]);
    let i = al_ok(db, &["insert-sym", "i"]);
    let len = al_ok(db, &["insert-length", &l]);
    let done = al_ok(db, &["insert-op", ">", &i, &len]);
    let empty = al_ok(db, &["insert-string", ""]);
    let element = al_ok(db, &["insert-dot", &l, &i]);
    let one = al_ok(db, &["insert-literal", "1"]);
    let next = al_ok(db, &["insert-op", "+", &i, &one]);
    let join_var = al_ok(db, &["insert-sym", "join"]);
    let rest = al_ok(db, &["insert-call", &join_var, &l, &next]);
    let joined = al_ok(db, &["insert-op", "..", &element, &rest]);
    let body = al_ok(db, &["insert-if", &done, &empty, &joined]);
    let join = al_ok(
        db,
        &[
            "insert-fennel-fn",
            "--name",
            "join",
            "l",
            "i",
            "--body",
            &body,
        ],
    );

    let quoted = al_ok(db, &["insert-string", "a\""]);
    let sep = al_ok(db, &["insert-string", ", "]);
    let three = al_ok(db, &["insert-literal", "3"]);
    let tostring = al_ok(db, &["insert-sym", "tostring"]);
    let three_str = al_ok(db, &["insert-call", &tostring, &three]);
    let list = al_ok(db, &["insert-list", &quoted, &sep, &three_str]);
    let start = al_ok(db, &["insert-literal", "1"]);
    let call = al_ok(db, &["insert-call", &join_var, &list, &start]);
    let program = al_ok(
        db,
        &[
            "insert-fennel-let",
            &format!("join={join}"),
            "--body",
            &call,
        ],
    );

    // `show` spells the string `a"` escaped, inside a list, as Fennel does.
    assert_eq!(
        al_ok(db, &["show", &program]),
        r#"(let [join (fn join [l i] (if (> i (# l)) "" (.. (. l i) (join l (+ i 1)))))] (join ["a\"" ", " (tostring 3)] 1))"#
    );
    let src = al_ok(db, &["compile", &program]);
    assert_eq!(run_fennel(src.as_bytes()), r#"a", 3"#);
}

#[test]
fn smallest_integer_stays_an_integer_through_export_compile_show_and_import() {
    let dir = tempfile::tempdir().unwrap();
    let db = dir.path().join("test.db");
    let db = db.to_str().unwrap();
    let min = i64::MIN.to_string();

    let id = al_ok(db, &["insert-literal", &min]);

    // show: spelled as the compiler spells it, since the shown text is
    // Fennel, and Lua reads the digits as a float.
    assert_eq!(al_ok(db, &["show", &id]), "(- -9223372036854775807 1)");

    // export: loads as an integer.
    let table = al_ok(db, &["export", &id]);
    let loaded = format!("(let [t {table}] (print t.value (math.type t.value)))");
    assert_eq!(run_fennel(loaded.as_bytes()), format!("{min}\tinteger"));

    // compile: runs as an integer, alone and as an operand.
    let src = al_ok(db, &["compile", &id]);
    assert_eq!(src, "(- -9223372036854775807 1)");
    let typed = format!("(let [v {src}] (print v (math.type v)))");
    assert_eq!(run_fennel(typed.as_bytes()), format!("{min}\tinteger"));
    let one = al_ok(db, &["insert-literal", "1"]);
    let sum = al_ok(db, &["insert-op", "+", &id, &one]);
    let src = al_ok(db, &["compile", &sum]);
    assert_eq!(run_fennel(src.as_bytes()), (i64::MIN + 1).to_string());

    // import: the same text comes back byte for byte, holding the same integer.
    let file = dir.path().join("min.fnl");
    std::fs::write(&file, &table).unwrap();
    let again = al_ok(db, &["import", file.to_str().unwrap()]);
    assert_eq!(al_ok(db, &["export", &again]), table);
    assert_eq!(al_ok(db, &["show", &again]), "(- -9223372036854775807 1)");
}
