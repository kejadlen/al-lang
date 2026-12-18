//! The Fennel-form node kinds through the CLI: inserting them, export and
//! import, the edit commands, and the macro forms that are refused.

use std::io::Write;
use std::process::{Command, Output, Stdio};

fn al(db: &str, args: &[&str]) -> Output {
    Command::new(env!("CARGO_BIN_EXE_al"))
        .args(["--db", db])
        .args(args)
        .output()
        .unwrap()
}

fn al_ok(db: &str, args: &[&str]) -> String {
    let output = al(db, args);
    assert!(
        output.status.success(),
        "al {args:?}: {}",
        String::from_utf8_lossy(&output.stderr)
    );
    let out = String::from_utf8(output.stdout).unwrap();
    out.strip_suffix('\n').unwrap_or(&out).to_string()
}

fn al_err(db: &str, args: &[&str]) -> String {
    let output = al(db, args);
    assert!(!output.status.success(), "al {args:?} succeeded");
    String::from_utf8(output.stderr).unwrap()
}

fn import(db: &str, src: &str) -> Output {
    let mut child = Command::new(env!("CARGO_BIN_EXE_al"))
        .args(["--db", db, "import", "-"])
        .stdin(Stdio::piped())
        .stdout(Stdio::piped())
        .stderr(Stdio::piped())
        .spawn()
        .unwrap();
    child
        .stdin
        .take()
        .unwrap()
        .write_all(src.as_bytes())
        .unwrap();
    child.wait_with_output().unwrap()
}

/// Builds, with one insert command per Fennel-form kind:
///
/// ```fennel
/// (fn sum [xs]
///   (var total 0)
///   (each [_ v (ipairs xs)] (set total (+ total v)))
///   (for [i 1 3 1] (set (. counts :n) (.. "" i)))
///   (local t {:kind "sum" :value total})
///   (let [k (. t :kind)] (do (if (not= k nil) (length xs) (not true)))))
/// ```
///
/// and returns the function's ID.
fn insert_every_kind(db: &str) -> String {
    let zero = al_ok(db, &["insert-literal", "0"]);
    let var = al_ok(db, &["insert-fennel-var", "total", &zero]);
    let ipairs = al_ok(db, &["insert-sym", "ipairs"]);
    let xs = al_ok(db, &["insert-sym", "xs"]);
    let iterate = al_ok(db, &["insert-call", &ipairs, &xs]);
    let total = al_ok(db, &["insert-sym", "total"]);
    let v = al_ok(db, &["insert-sym", "v"]);
    let sum = al_ok(db, &["insert-op", "+", &total, &v]);
    let add = al_ok(db, &["insert-set", &total, &sum]);
    let each = al_ok(
        db,
        &[
            "insert-each",
            "_",
            "v",
            "--iterator",
            &iterate,
            "--body",
            &add,
        ],
    );
    let one = al_ok(db, &["insert-literal", "1"]);
    let three = al_ok(db, &["insert-literal", "3"]);
    let counts = al_ok(db, &["insert-sym", "counts"]);
    let n = al_ok(db, &["insert-string", "n"]);
    let slot = al_ok(db, &["insert-dot", &counts, &n]);
    let empty = al_ok(db, &["insert-string", ""]);
    let i = al_ok(db, &["insert-sym", "i"]);
    let text = al_ok(db, &["insert-op", "..", &empty, &i]);
    let store = al_ok(db, &["insert-set", &slot, &text]);
    let count = al_ok(
        db,
        &["insert-for", "i", &one, &three, &one, "--body", &store],
    );
    let name = al_ok(db, &["insert-string", "sum"]);
    let table = al_ok(
        db,
        &[
            "insert-table",
            &format!("kind={name}"),
            &format!("value={total}"),
        ],
    );
    let local = al_ok(db, &["insert-local", "t", &table]);
    let t = al_ok(db, &["insert-sym", "t"]);
    let kind = al_ok(db, &["insert-string", "kind"]);
    let read = al_ok(db, &["insert-dot", &t, &kind]);
    let k = al_ok(db, &["insert-sym", "k"]);
    let nil = al_ok(db, &["insert-nil"]);
    let present = al_ok(db, &["insert-op", "not=", &k, &nil]);
    let length = al_ok(db, &["insert-op", "length", &xs]);
    let truth = al_ok(db, &["insert-bool", "true"]);
    let not = al_ok(db, &["insert-op", "not", &truth]);
    let pick = al_ok(db, &["insert-if", &present, &length, &not]);
    let block = al_ok(db, &["insert-do", &pick]);
    let let_ = al_ok(
        db,
        &["insert-fennel-let", &format!("k={read}"), "--body", &block],
    );
    al_ok(
        db,
        &[
            "insert-fennel-fn",
            "--name",
            "sum",
            "xs",
            "--body",
            &var,
            &each,
            &count,
            &local,
            &let_,
        ],
    )
}

#[test]
fn every_fennel_form_inserts_exports_and_imports_back() {
    let dir = tempfile::tempdir().unwrap();
    let db = dir.path().join("a.db");
    let db = db.to_str().unwrap();
    let root = insert_every_kind(db);
    let exported = al_ok(db, &["export", &root]);
    for head in [
        "{:kind :fennel-fn :name \"sum\" :params [\"xs\"] :children [",
        "{:kind :fennel-var :name \"total\" :children [",
        "{:kind :each :names [\"_\" \"v\"] :children [",
        "{:kind :set :children [",
        "{:kind \"+\" :children [",
        "{:kind :for :name \"i\" :children [",
        "{:kind \".\" :children [",
        "{:kind \"..\" :children [",
        "{:kind :local :name \"t\" :children [",
        "{:kind :table :keys [\"kind\" \"value\"] :children [",
        "{:kind :fennel-let :names [\"k\"] :children [",
        "{:kind :do :children [",
        "{:kind :if :children [",
        "{:kind \"not=\" :children [",
        "{:kind :length :children [",
        "{:kind :not :children [",
        "{:kind :sym :name \"ipairs\"}",
        "{:kind :nil}",
    ] {
        assert!(
            exported.lines().any(|line| line == head),
            "{head}\n{exported}"
        );
    }

    let copy = dir.path().join("b.db");
    let copy = copy.to_str().unwrap();
    let output = import(copy, &exported);
    assert!(
        output.status.success(),
        "{}",
        String::from_utf8_lossy(&output.stderr)
    );
    let id = String::from_utf8(output.stdout).unwrap();
    assert_eq!(al_ok(copy, &["export", id.trim()]), exported);

    let tree = al_ok(db, &["tree", &root, "--depth", "1"]);
    assert!(
        tree.starts_with(&format!("{root} fennel-fn sum [xs]\n")),
        "{tree}"
    );
}

#[test]
fn insert_commands_refuse_macro_forms() {
    let dir = tempfile::tempdir().unwrap();
    let db = dir.path().join("a.db");
    let db = db.to_str().unwrap();
    let one = al_ok(db, &["insert-literal", "1"]);
    let cases: Vec<Vec<&str>> = vec![
        vec!["insert-sym", "macro"],
        vec!["insert-sym", "import-macros"],
        vec!["insert-sym", "macros"],
        vec!["insert-sym", "eval-compiler"],
        vec!["insert-fennel-fn", "--name", "macro", "--body", &one],
        vec!["insert-fennel-fn", "import-macros", "--body", &one],
        vec!["insert-fennel-let", "macros=1", "--body", &one],
        vec!["insert-local", "eval-compiler", &one],
        vec!["insert-fennel-var", "macro", &one],
        vec!["insert-each", "macro", "--iterator", &one, "--body", &one],
        vec!["insert-for", "macros", &one, &one, &one, "--body", &one],
    ];
    for args in cases {
        let err = al_err(db, &args);
        assert!(
            err.contains("is a Fennel macro form, and Al has no macros"),
            "{args:?}: {err}"
        );
    }
    // Nothing was inserted but the literal.
    assert_eq!(al_ok(db, &["insert-nil"]), "2");

    // Other syntax is refused too, with its own reason.
    let err = al_err(db, &["insert-sym", "when"]);
    assert!(
        err.contains("`when` is a Fennel special form or built-in macro"),
        "{err}"
    );
}

#[test]
fn import_refuses_macro_forms_with_a_line_and_column() {
    let dir = tempfile::tempdir().unwrap();
    let db = dir.path().join("a.db");
    let db = db.to_str().unwrap();
    let src = "{:kind :call :children [\n{:kind :sym :name \"import-macros\"}\n{:kind :str :value \"m\"}\n]}";
    let output = import(db, src);
    assert!(!output.status.success());
    let err = String::from_utf8(output.stderr).unwrap();
    assert!(
        err.contains(
            "line 2, column 19: `import-macros` is a Fennel macro form, and Al has no macros"
        ),
        "{err}"
    );
    let src = "{:kind :fennel-fn :name \"macro\" :params [] :children [{:kind :nil}]}";
    let err = String::from_utf8(import(db, src).stderr).unwrap();
    assert!(
        err.contains("line 1, column 25: `macro` is a Fennel macro form"),
        "{err}"
    );
    // A failed import leaves the store empty.
    assert_eq!(al_ok(db, &["insert-nil"]), "1");
}

#[test]
fn compile_and_show_say_the_fennel_forms_come_later() {
    let dir = tempfile::tempdir().unwrap();
    let db = dir.path().join("a.db");
    let db = db.to_str().unwrap();
    let one = al_ok(db, &["insert-literal", "1"]);
    let x = al_ok(db, &["insert-sym", "x"]);
    let list = al_ok(db, &["insert-list", &one, &x]);
    let err = al_err(db, &["compile", &list]);
    assert!(
        err.contains(
            "can't compile a `sym` node yet: the seed compiler knows only Al's original node kinds"
        ),
        "{err}"
    );
    let err = al_err(db, &["show", &list]);
    assert!(
        err.contains(
            "can't show a `sym` node yet: the show program knows only Al's original node kinds"
        ),
        "{err}"
    );
}

#[test]
fn multi_branch_if_compiles_with_the_shared_if_kind() {
    let dir = tempfile::tempdir().unwrap();
    let db = dir.path().join("a.db");
    let db = db.to_str().unwrap();
    // (if false 1 (== 1 2) 2 3) and (if false 1), with Al's original kinds.
    let no = al_ok(db, &["insert-bool", "false"]);
    let one = al_ok(db, &["insert-literal", "1"]);
    let two = al_ok(db, &["insert-literal", "2"]);
    let three = al_ok(db, &["insert-literal", "3"]);
    let same = al_ok(db, &["insert-operation", "==", &one, &two]);
    let chain = al_ok(db, &["insert-if", &no, &one, &same, &two, &three]);
    let short = al_ok(db, &["insert-if", &no, &one]);
    let list = al_ok(db, &["insert-list", &chain, &short]);
    let src = al_ok(db, &["compile", &list]);
    let output = Command::new("fennel")
        .args(["-e", &format!("(let [r {src}] (print (. r 1) (. r 2)))")])
        .output()
        .expect("fennel on PATH");
    assert!(
        output.status.success(),
        "{}",
        String::from_utf8_lossy(&output.stderr)
    );
    assert_eq!(String::from_utf8(output.stdout).unwrap().trim(), "3\tnil");
    let err = al_err(db, &["insert-if", &no]);
    assert!(err.contains("2 values required"), "{err}");
}

#[test]
fn edit_commands_change_fennel_forms_in_place() {
    let dir = tempfile::tempdir().unwrap();
    let db = dir.path().join("a.db");
    let db = db.to_str().unwrap();
    let root = insert_every_kind(db);
    let tree = al_ok(db, &["tree", &root]);
    let id_of = |needle: &str| -> String {
        let line = tree
            .lines()
            .find(|line| line.ends_with(needle))
            .unwrap_or_else(|| panic!("{needle} in\n{tree}"));
        line.split_whitespace().next().unwrap().to_string()
    };

    // Make the function anonymous, then name it again.
    al_ok(db, &["set-name", &root]);
    assert!(al_ok(db, &["export", &root]).starts_with("{:kind :fennel-fn :params [\"xs\"]"));
    al_ok(db, &["set-name", &root, "total-of"]);
    let err = al_err(db, &["set-name", &root, "macro"]);
    assert!(err.contains("Al has no macros"), "{err}");

    // Rename the loop's names, a table key, and a symbol.
    al_ok(db, &["set-names", &id_of("each [_ v]"), "i", "v"]);
    al_ok(db, &["set-names", &id_of("table"), "kind", "total"]);
    al_ok(db, &["set-name", &id_of("sym ipairs"), "pairs"]);
    // Add a body expression to the function, and an operand to `..`.
    let nil = al_ok(db, &["insert-nil"]);
    al_ok(db, &["insert-child", &root, "6", &nil]);
    al_ok(db, &["insert-child", &id_of(": .."), "3", &nil]);
    al_ok(db, &["set-op", &id_of(": .."), "and"]);
    let exported = al_ok(db, &["export", &root]);
    for line in [
        "{:kind :fennel-fn :name \"total-of\" :params [\"xs\"] :children [",
        "{:kind :each :names [\"i\" \"v\"] :children [",
        "{:kind :table :keys [\"kind\" \"total\"] :children [",
        "{:kind :sym :name \"pairs\"}",
        "{:kind :and :children [",
    ] {
        assert!(exported.lines().any(|l| l == line), "{line}\n{exported}");
    }
    assert!(exported.ends_with("]}\n{:kind :nil}\n]}"), "{exported}");

    // A set's target can't become a literal.
    let set = id_of("body: set");
    let err = al_err(db, &["set-child", &set, "1", &nil]);
    assert!(
        err.contains("set assigns to a `sym` or a `.` node"),
        "{err}"
    );
}
