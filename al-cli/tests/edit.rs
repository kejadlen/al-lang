//! `al import`, `al tree`, `al parents`, and the edit commands, end to end.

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

/// Runs one `al` command that must succeed, returning stdout without its
/// final newline.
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

/// Runs one `al` command that must fail, returning stderr.
fn al_err(db: &str, args: &[&str]) -> String {
    let output = al(db, args);
    assert!(!output.status.success(), "al {args:?} succeeded");
    String::from_utf8(output.stderr).unwrap()
}

/// Compiles `id` and evaluates the Fennel, returning what it prints.
fn run(db: &str, id: &str) -> String {
    let src = al_ok(db, &["compile", id]);
    let output = Command::new("fennel")
        .args(["-e", &format!("(print {src})")])
        .output()
        .expect("fennel on PATH");
    assert!(
        output.status.success(),
        "{}",
        String::from_utf8_lossy(&output.stderr)
    );
    String::from_utf8(output.stdout).unwrap().trim().to_string()
}

/// Inserts `(let [fact (fn fact [n] (if (< n 2) 1 (* n (fact (- n 1)))))] (fact 10))`
/// with the insert commands and returns the let's ID.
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
    let f = al_ok(db, &["insert-fn", "--name", "fact", "n", "--body", &body]);
    let ten = al_ok(db, &["insert-literal", "10"]);
    let call = al_ok(db, &["insert-call", &fact, &ten]);
    al_ok(db, &["insert-let", &format!("fact={f}"), "--body", &call])
}

/// The ID on the one line of `al tree` output that ends with `suffix`.
fn find(tree: &str, suffix: &str) -> String {
    let lines: Vec<&str> = tree.lines().filter(|l| l.ends_with(suffix)).collect();
    let [line] = lines.as_slice() else {
        panic!("expected one line ending {suffix:?} in:\n{tree}");
    };
    line.split_whitespace().next().unwrap().to_string()
}

fn temp_db() -> (tempfile::TempDir, String) {
    let dir = tempfile::tempdir().unwrap();
    let db = dir.path().join("test.db").to_str().unwrap().to_string();
    (dir, db)
}

#[test]
fn factorial_edited_from_10_to_5_gives_120() {
    let (_dir, db) = temp_db();
    let root = insert_factorial_program(&db);
    assert_eq!(run(&db, &root), "3628800");

    let tree = al_ok(&db, &["tree", &root]);
    let ten = find(&tree, ": int 10");
    al_ok(&db, &["set-value", &ten, "5"]);

    assert_eq!(run(&db, &root), "120");
    assert!(al_ok(&db, &["export", &root]).contains("{:kind :int :value 5}"));
}

#[test]
fn factorial_edited_by_replacing_the_argument_gives_120() {
    let (_dir, db) = temp_db();
    let root = insert_factorial_program(&db);
    let ten = find(&al_ok(&db, &["tree", &root]), ": int 10");
    let call = find(&al_ok(&db, &["tree", &root]), "body: call");
    assert_eq!(al_ok(&db, &["parents", &ten]), format!("{call} 2"));

    let five = al_ok(&db, &["insert-literal", "5"]);
    al_ok(&db, &["set-child", &call, "2", &five]);
    assert_eq!(run(&db, &root), "120");

    // Put the 10 back by replacing the 5 wherever it is used.
    al_ok(&db, &["replace", &five, &ten]);
    assert_eq!(run(&db, &root), "3628800");
}

#[test]
fn tree_shows_ids_positions_and_binding_names() {
    let (_dir, db) = temp_db();
    let root = insert_factorial_program(&db);
    assert_eq!(
        al_ok(&db, &["tree", &root]),
        "\
13 let [fact]
10   1 fact: fn fact [n]
 9     1: if
 3       1: <
 1         1: sym n
 2         2: int 2
 4       2: int 1
 8       3: *
 1         1: sym n
 7         2: call
 6           1: sym fact
 5           2: -
 1             1: sym n
 4             2: int 1
12   2 body: call
 6     1: sym fact
11     2: int 10"
    );
    assert_eq!(
        al_ok(&db, &["tree", &root, "--depth", "1"]),
        "13 let [fact]\n10   1 fact: fn fact [n] ...\n12   2 body: call ..."
    );
}

#[test]
fn export_import_export_is_identical() {
    let (dir, db) = temp_db();
    let root = insert_factorial_program(&db);
    // `al export` prints a trailing newline; the file keeps it.
    let exported = al(&db, &["export", &root]).stdout;
    let file = dir.path().join("fact.fnl");
    std::fs::write(&file, &exported).unwrap();

    let (_dir2, other) = temp_db();
    let imported = al_ok(&other, &["import", file.to_str().unwrap()]);
    // The CLI build shares nodes (`var n` is one entity used three times);
    // the export spells each use out, and import makes a node for each.
    assert_eq!(imported, "17");
    assert_eq!(al(&other, &["export", &imported]).stdout, exported);

    // `-` reads stdin.
    let mut child = Command::new(AL)
        .env("AL_RUST", AL_RUST)
        .args(["--db", &other, "import", "-"])
        .stdin(Stdio::piped())
        .stdout(Stdio::piped())
        .spawn()
        .unwrap();
    child.stdin.take().unwrap().write_all(&exported).unwrap();
    let output = child.wait_with_output().unwrap();
    assert!(output.status.success());
    assert_eq!(String::from_utf8(output.stdout).unwrap(), "34\n");
    assert_eq!(al(&other, &["export", "34"]).stdout, exported);
    assert_eq!(run(&other, "34"), "3628800");
}

#[test]
fn import_reports_where_a_file_is_wrong() {
    let (dir, db) = temp_db();
    let file = dir.path().join("bad.fnl");
    std::fs::write(
        &file,
        "{:kind :list\n :children [{:kind :int :value 1}\n            {:kind :sym :name \"2x\"}]}\n",
    )
    .unwrap();
    let path = file.to_str().unwrap();
    let err = al_err(&db, &["import", path]);
    assert!(err.contains(&format!("couldn't import {path}")), "{err}");
    // The checker names the node by its path from the root.
    assert!(err.contains("invalid symbol \"2x\""), "{err}");
    assert!(path_follows(&err, &["list", "  2: sym"]), "{err}");
    // Nothing was inserted.
    assert_eq!(al_ok(&db, &["insert-literal", "1"]), "1");

    let missing = dir.path().join("missing.fnl");
    let missing = missing.to_str().unwrap();
    let err = al_err(&db, &["import", missing]);
    assert!(err.contains(&format!("couldn't read {missing}")), "{err}");
}

/// Imports `src`, a tree, from a file, and returns the root's ID.
fn import(db: &str, src: &str) -> String {
    let file = format!("{db}.import.fnl");
    std::fs::write(&file, src).unwrap();
    al_ok(db, &["import", &file])
}

#[test]
fn edit_commands_change_fields_and_children() {
    let (_dir, db) = temp_db();
    // (let [add (fn [a b] (+ a b)) xs [1 2]] (add (. xs 1) (# xs)))
    let root = import(
        &db,
        r#"{:kind :let :names ["add" "xs"]
            :children [{:kind :fn :params ["a" "b"]
                        :children [{:kind "+"
                                    :children [{:kind :sym :name "a"} {:kind :sym :name "b"}]}]}
                       {:kind :list :children [{:kind :int :value 1} {:kind :int :value 2}]}
                       {:kind :call
                        :children [{:kind :sym :name "add"}
                                   {:kind "."
                                    :children [{:kind :sym :name "xs"} {:kind :int :value 1}]}
                                   {:kind :length :children [{:kind :sym :name "xs"}]}]}]}"#,
    );
    assert_eq!(run(&db, &root), "3");
    let tree = al_ok(&db, &["tree", &root]);
    let plus = find(&tree, ": +");
    let list = find(&tree, "xs: list");
    let func = find(&tree, "add: fn [a b]");
    let first = find(&tree, "2: .");

    al_ok(&db, &["set-op", &plus, "*"]);
    assert_eq!(run(&db, &root), "2"); // 1 * 2

    let three = al_ok(&db, &["insert-literal", "3"]);
    al_ok(&db, &["insert-child", &list, "3", &three]);
    assert_eq!(run(&db, &root), "3"); // 1 * 3

    al_ok(&db, &["remove-child", &list, "1"]);
    assert_eq!(run(&db, &root), "4"); // 2 * 2

    // Rename the parameters and the symbols that use them.
    al_ok(&db, &["set-params", &func, "x", "y"]);
    for (old, new) in [("a", "x"), ("b", "y")] {
        let var = find(&al_ok(&db, &["tree", &root]), &format!(": sym {old}"));
        al_ok(&db, &["set-name", &var, new]);
    }
    assert_eq!(run(&db, &root), "4");

    // Bind k to -10 just before the body, and use it as the first argument.
    let ten = al_ok(&db, &["insert-literal", "10"]);
    al_ok(&db, &["insert-child", &root, "3", &ten, "--name", "k"]);
    al_ok(&db, &["set-value", &ten, "-10"]);
    let k = al_ok(&db, &["insert-sym", "k"]);
    al_ok(&db, &["replace", &first, &k]);
    assert_eq!(run(&db, &root), "-20");

    al_ok(&db, &["set-names", &root, "mul", "xs", "k"]);
    let callee = find(&al_ok(&db, &["tree", &root]), "1: sym add");
    al_ok(&db, &["set-name", &callee, "mul"]);
    assert_eq!(run(&db, &root), "-20");

    assert_eq!(
        al_ok(&db, &["tree", &root, "--depth", "1"]),
        format!(
            "{root} let [mul xs k]\n {func}   1 mul: fn [x y] ...\n {list}   2 xs: list ...\n{ten}   3 k: int -10\n{}   4 body: call ...",
            al_ok(&db, &["parents", &k]).split(' ').next().unwrap()
        )
    );

    let s = al_ok(&db, &["insert-string", "x"]);
    al_ok(&db, &["set-value", &s, "-not a flag"]);
    assert_eq!(
        al_ok(&db, &["export", &s]),
        r#"{:kind :str :value "-not a flag"}"#
    );
}

#[test]
fn edit_errors_explain_what_went_wrong() {
    let (_dir, db) = temp_db();
    let root = insert_factorial_program(&db);
    let err = al_err(&db, &["set-value", "1", "5"]);
    assert!(
        err.contains("entity 1 is a `sym` node; set-value works on int, bool, and str nodes"),
        "{err}"
    );
    let err = al_err(&db, &["set-child", "3", "3", "2"]);
    assert!(
        err.contains("entity 3 (a `<` node) has no position 3 for set-child: its children are at positions 1 to 2"),
        "{err}"
    );
    let err = al_err(&db, &["set-child", "3", "1", &root]);
    assert!(err.contains("the tree would contain itself"), "{err}");
    // Without --name, a let's insert-child adds a body expression.
    let err = al_err(&db, &["insert-child", &root, "1", "2"]);
    assert!(
        err.contains("(a `let` node) has no position 1 for insert-child: use 2 to 3, or give --name to add a binding at 1 to 2"),
        "{err}"
    );
    let err = al_err(&db, &["replace", &root, "2"]);
    assert!(err.contains("has no parent"), "{err}");
    assert_eq!(run(&db, &root), "3628800");
}

#[test]
fn insert_child_adds_a_binding_before_the_first() {
    let (_dir, db) = temp_db();
    let root = insert_factorial_program(&db);
    // (let [base 5 fact ...] (fact base)): base is bound before fact, so
    // the body can use it.
    let five = al_ok(&db, &["insert-literal", "5"]);
    al_ok(&db, &["insert-child", &root, "1", &five, "--name", "base"]);
    let base = al_ok(&db, &["insert-sym", "base"]);
    let ten = find(&al_ok(&db, &["tree", &root]), "2: int 10");
    al_ok(&db, &["replace", &ten, &base]);
    assert_eq!(
        al_ok(&db, &["tree", &root, "--depth", "1"]),
        format!(
            "{root} let [base fact]\n{five}   1 base: int 5\n10   2 fact: fn fact [n] ...\n12   3 body: call ..."
        )
    );
    assert_eq!(run(&db, &root), "120");
}

#[test]
fn help_lists_the_new_commands() {
    let (_dir, db) = temp_db();
    let help = al_ok(&db, &["--help"]);
    for command in [
        "import",
        "tree",
        "path",
        "parents",
        "set-child",
        "replace",
        "insert-child",
        "remove-child",
        "set-value",
        "set-name",
        "set-op",
        "set-params",
        "set-names",
        "insert-literal",
    ] {
        assert!(
            help.contains(&format!("  {command} ")),
            "{command}:\n{help}"
        );
    }
}

#[test]
fn path_of_a_nested_node_feeds_set_child() {
    let (_dir, db) = temp_db();
    let root = insert_factorial_program(&db);
    let tree = al_ok(&db, &["tree", &root]);
    let ten = find(&tree, "2: int 10");
    let path = al_ok(&db, &["path", &ten]);
    // Each line's position, with the ID of the line above, is set-child's
    // PARENT and POSITION.
    let ids: Vec<&str> = path
        .lines()
        .map(|l| l.split_whitespace().next().unwrap())
        .collect();
    assert_eq!(ids.len(), 3, "{path}");
    assert_eq!(ids[0], root);
    assert_eq!(ids[2], ten);
    let lines: Vec<&str> = path.lines().collect();
    assert!(lines[0].ends_with("let [fact]"), "{path}");
    assert!(lines[1].ends_with("2 body: call"), "{path}");
    assert!(lines[2].ends_with("2: int 10"), "{path}");
    let five = al_ok(&db, &["insert-literal", "5"]);
    let position = lines[2]
        .split_whitespace()
        .nth(1)
        .unwrap()
        .trim_end_matches(':');
    al_ok(&db, &["set-child", ids[1], position, &five]);
    assert_eq!(run(&db, &root), "120");
}

#[test]
fn path_of_a_root_is_its_own_line() {
    let (_dir, db) = temp_db();
    let root = insert_factorial_program(&db);
    assert_eq!(al_ok(&db, &["path", &root]), format!("{root} let [fact]"));
}

#[test]
fn path_of_a_shared_node_shows_every_path() {
    let (_dir, db) = temp_db();
    let root = insert_factorial_program(&db);
    let tree = al_ok(&db, &["tree", &root]);
    // `fact` the call's callee is the same entity inside the function.
    let fact = tree
        .lines()
        .find(|l| l.ends_with("1: sym fact"))
        .and_then(|l| l.split_whitespace().next())
        .unwrap()
        .to_string();
    let parents = al_ok(&db, &["parents", &fact]);
    assert_eq!(parents.lines().count(), 2, "{parents}");
    let path = al_ok(&db, &["path", &fact]);
    assert!(path.starts_with("path 1 of 2\n"), "{path}");
    assert!(path.contains("\n\npath 2 of 2\n"), "{path}");
    // Both chains start at the root and end at the shared node.
    for block in path.split("\n\n") {
        let lines: Vec<&str> = block.lines().skip(1).collect();
        assert!(lines[0].trim().starts_with(&root), "{block}");
        assert!(
            lines.last().unwrap().contains(&format!("{fact} ")),
            "{block}"
        );
    }
    assert!(path.contains("1 fact: fn fact [n]"), "{path}");
    assert!(path.contains("2 body: call"), "{path}");
}

#[test]
fn path_of_a_missing_entity_fails() {
    let (_dir, db) = temp_db();
    let err = al_err(&db, &["path", "99"]);
    assert!(err.contains("99"), "{err}");
}

/// `s` without its ANSI color codes, such as `\x1b[0m`.
fn without_colors(s: &str) -> String {
    let mut out = String::new();
    let mut rest = s;
    while let Some(start) = rest.find("\x1b[") {
        out.push_str(&rest[..start]);
        rest = &rest[start..];
        rest = rest.find('m').map_or("", |end| &rest[end + 1..]);
    }
    out.push_str(rest);
    out
}

/// Whether `err` has `path`'s lines in a row, each with the same
/// indentation added (the error report indents a multi-line cause), so the
/// path's own indentation is kept.
fn path_follows(err: &str, path: &[&str]) -> bool {
    let err = without_colors(err);
    let lines: Vec<&str> = err.lines().collect();
    lines.windows(path.len()).any(|window| {
        let indent = window[0].len() - window[0].trim_start().len();
        window.iter().zip(path).all(|(line, want)| {
            line.get(indent..) == Some(want) && line[..indent].trim().is_empty()
        })
    })
}
