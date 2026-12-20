//! The Fennel-form node kinds through the CLI: inserting them, export and
//! import, the edit commands, the macro forms that are refused, and
//! programs built from them through `al compile` and `al show`.

use std::io::Write;
use std::process::{Command, Output, Stdio};

/// The `al` command, the Al CLI, and the Rust binary it hands the commands
/// it doesn't handle yet to.
const AL: &str = concat!(env!("CARGO_MANIFEST_DIR"), "/../bin/al");
const AL_RUST: &str = env!("CARGO_BIN_EXE_al-rust");

fn al(db: &str, args: &[&str]) -> Output {
    Command::new(AL)
        .env("AL_RUST", AL_RUST)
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
    let mut child = Command::new(AL)
        .env("AL_RUST", AL_RUST)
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
    let var = al_ok(db, &["insert-var", "total", &zero]);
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
    let let_ = al_ok(db, &["insert-let", &format!("k={read}"), "--body", &block]);
    al_ok(
        db,
        &[
            "insert-fn",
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
        "{:kind :fn :name \"sum\" :params [\"xs\"] :children [",
        "{:kind :var :name \"total\" :children [",
        "{:kind :each :names [\"_\" \"v\"] :children [",
        "{:kind :set :children [",
        "{:kind \"+\" :children [",
        "{:kind :for :name \"i\" :children [",
        "{:kind \".\" :children [",
        "{:kind \"..\" :children [",
        "{:kind :local :name \"t\" :children [",
        "{:kind :table :keys [\"kind\" \"value\"] :children [",
        "{:kind :let :names [\"k\"] :children [",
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
    assert!(tree.starts_with(&format!("{root} fn sum [xs]\n")), "{tree}");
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
        vec!["insert-fn", "--name", "macro", "--body", &one],
        vec!["insert-fn", "import-macros", "--body", &one],
        vec!["insert-let", "macros=1", "--body", &one],
        vec!["insert-local", "eval-compiler", &one],
        vec!["insert-var", "macro", &one],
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
fn import_refuses_macro_forms_naming_the_node() {
    let dir = tempfile::tempdir().unwrap();
    let db = dir.path().join("a.db");
    let db = db.to_str().unwrap();
    let src = "{:kind :call :children [\n{:kind :sym :name \"import-macros\"}\n{:kind :str :value \"m\"}\n]}";
    let output = import(db, src);
    assert!(!output.status.success());
    let err = String::from_utf8(output.stderr).unwrap();
    assert!(
        err.contains(
            "`import-macros` is a Fennel macro form, and Al has no macros: a program is the tree in the store, and a macro would run a different program from the one stored"
        ),
        "{err}"
    );
    let src = "{:kind :fn :name \"macro\" :params [] :children [{:kind :nil}]}";
    let err = String::from_utf8(import(db, src).stderr).unwrap();
    assert!(err.contains("`macro` is a Fennel macro form"), "{err}");
    // A failed import leaves the store empty.
    assert_eq!(al_ok(db, &["insert-nil"]), "1");
}

/// Evaluates Fennel `source` and returns its value as `tostring` prints it.
fn fennel_value(source: &str) -> String {
    let output = Command::new("fennel")
        .args(["-e", &format!("(print (tostring {source}))")])
        .output()
        .expect("fennel on PATH");
    assert!(
        output.status.success(),
        "{source}\n{}",
        String::from_utf8_lossy(&output.stderr)
    );
    String::from_utf8(output.stdout).unwrap().trim().to_string()
}

/// `al compile ROOT` run with fennel gives `value`, and so does `al show
/// ROOT`, which prints the same program as Fennel.
fn compiles_and_shows_to(db: &str, root: &str, value: &str) {
    let compiled = al_ok(db, &["compile", root]);
    assert_eq!(fennel_value(&compiled), value, "compiled: {compiled}");
    let shown = al_ok(db, &["show", root]);
    assert_eq!(fennel_value(&shown), value, "shown: {shown}");
}

#[test]
fn recursive_factorial_compiles_and_shows() {
    let dir = tempfile::tempdir().unwrap();
    let db = dir.path().join("a.db");
    let db = db.to_str().unwrap();
    // (let [fact (fn fact [n] (if (= n 0) 1 (* n (fact (- n 1)))))] (fact 10))
    let n = al_ok(db, &["insert-sym", "n"]);
    let zero = al_ok(db, &["insert-literal", "0"]);
    let one = al_ok(db, &["insert-literal", "1"]);
    let done = al_ok(db, &["insert-op", "=", &n, &zero]);
    let fact = al_ok(db, &["insert-sym", "fact"]);
    let less = al_ok(db, &["insert-op", "-", &n, &one]);
    let recur = al_ok(db, &["insert-call", &fact, &less]);
    let product = al_ok(db, &["insert-op", "*", &n, &recur]);
    let pick = al_ok(db, &["insert-if", &done, &one, &product]);
    let function = al_ok(db, &["insert-fn", "--name", "fact", "n", "--body", &pick]);
    let ten = al_ok(db, &["insert-literal", "10"]);
    let call = al_ok(db, &["insert-call", &fact, &ten]);
    let root = al_ok(
        db,
        &["insert-let", &format!("fact={function}"), "--body", &call],
    );
    assert_eq!(
        al_ok(db, &["compile", &root]),
        "(let [fact (fn fact [n] (if (= n 0) 1 (* n (fact (- n 1)))))] (fact 10))"
    );
    compiles_and_shows_to(db, &root, "3628800");
}

#[test]
fn string_concat_with_tostring_compiles_and_shows() {
    let dir = tempfile::tempdir().unwrap();
    let db = dir.path().join("a.db");
    let db = db.to_str().unwrap();
    // (.. "n=" (tostring 42) "!")
    let prefix = al_ok(db, &["insert-string", "n="]);
    let tostring = al_ok(db, &["insert-sym", "tostring"]);
    let n = al_ok(db, &["insert-literal", "42"]);
    let text = al_ok(db, &["insert-call", &tostring, &n]);
    let bang = al_ok(db, &["insert-string", "!"]);
    let root = al_ok(db, &["insert-op", "..", &prefix, &text, &bang]);
    compiles_and_shows_to(db, &root, "n=42!");
}

#[test]
fn key_value_table_read_with_dot_compiles_and_shows() {
    let dir = tempfile::tempdir().unwrap();
    let db = dir.path().join("a.db");
    let db = db.to_str().unwrap();
    // (let [t {:a 1 "two words" 2}] (+ (. t :a) (. t "two words")))
    let one = al_ok(db, &["insert-literal", "1"]);
    let two = al_ok(db, &["insert-literal", "2"]);
    let table = al_ok(
        db,
        &[
            "insert-table",
            &format!("a={one}"),
            &format!("two words={two}"),
        ],
    );
    let t = al_ok(db, &["insert-sym", "t"]);
    let a = al_ok(db, &["insert-string", "a"]);
    let two_words = al_ok(db, &["insert-string", "two words"]);
    let first = al_ok(db, &["insert-dot", &t, &a]);
    let second = al_ok(db, &["insert-dot", &t, &two_words]);
    let sum = al_ok(db, &["insert-op", "+", &first, &second]);
    let root = al_ok(db, &["insert-let", &format!("t={table}"), "--body", &sum]);
    compiles_and_shows_to(db, &root, "3");
}

#[test]
fn each_over_ipairs_sums_a_list_and_shows() {
    let dir = tempfile::tempdir().unwrap();
    let db = dir.path().join("a.db");
    let db = db.to_str().unwrap();
    // (do (var total 0) (each [_ v (ipairs [1 2 3 4])] (set total (+ total v))) total)
    let zero = al_ok(db, &["insert-literal", "0"]);
    let var = al_ok(db, &["insert-var", "total", &zero]);
    let numbers: Vec<String> = ["1", "2", "3", "4"]
        .iter()
        .map(|n| al_ok(db, &["insert-literal", n]))
        .collect();
    let mut args = vec!["insert-list"];
    args.extend(numbers.iter().map(String::as_str));
    let list = al_ok(db, &args);
    let ipairs = al_ok(db, &["insert-sym", "ipairs"]);
    let iterate = al_ok(db, &["insert-call", &ipairs, &list]);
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
    let root = al_ok(db, &["insert-do", &var, &each, &total]);
    compiles_and_shows_to(db, &root, "10");
}

#[test]
fn set_on_a_var_compiles_and_shows() {
    let dir = tempfile::tempdir().unwrap();
    let db = dir.path().join("a.db");
    let db = db.to_str().unwrap();
    // (do (var x 1) (set x (+ x 41)) x)
    let one = al_ok(db, &["insert-literal", "1"]);
    let var = al_ok(db, &["insert-var", "x", &one]);
    let x = al_ok(db, &["insert-sym", "x"]);
    let n = al_ok(db, &["insert-literal", "41"]);
    let sum = al_ok(db, &["insert-op", "+", &x, &n]);
    let set = al_ok(db, &["insert-set", &x, &sum]);
    let root = al_ok(db, &["insert-do", &var, &set, &x]);
    compiles_and_shows_to(db, &root, "42");
}

#[test]
fn multi_branch_if_compiles_with_the_shared_if_kind() {
    let dir = tempfile::tempdir().unwrap();
    let db = dir.path().join("a.db");
    let db = db.to_str().unwrap();
    // (if false 1 (= 1 2) 2 3) and (if false 1).
    let no = al_ok(db, &["insert-bool", "false"]);
    let one = al_ok(db, &["insert-literal", "1"]);
    let two = al_ok(db, &["insert-literal", "2"]);
    let three = al_ok(db, &["insert-literal", "3"]);
    let same = al_ok(db, &["insert-op", "=", &one, &two]);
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
    let exported = al_ok(db, &["export", &root]);
    let anonymous = "{:kind :fn :params [\"xs\"]";
    assert!(exported.starts_with(anonymous), "{exported}");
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
        "{:kind :fn :name \"total-of\" :params [\"xs\"] :children [",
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
        err.contains("a :set node assigns to a :sym or a :. node, but its target is a :nil node"),
        "{err}"
    );
}
