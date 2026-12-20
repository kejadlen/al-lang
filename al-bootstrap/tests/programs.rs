//! The checked-in program sources, programs/*.al.fnl: each is exactly what
//! `al export` prints for it, the compiler and the show program bind the
//! same helpers, and the checker accepts every program and example.

use std::process::Command;

use al_bootstrap::compile::compile;
use al_lib::db::Database;

const SOURCES: [&str; 8] = [
    concat!(env!("CARGO_MANIFEST_DIR"), "/programs/compiler.al.fnl"),
    concat!(env!("CARGO_MANIFEST_DIR"), "/programs/show.al.fnl"),
    concat!(env!("CARGO_MANIFEST_DIR"), "/programs/check.al.fnl"),
    concat!(env!("CARGO_MANIFEST_DIR"), "/programs/export.al.fnl"),
    concat!(env!("CARGO_MANIFEST_DIR"), "/programs/outline.al.fnl"),
    concat!(env!("CARGO_MANIFEST_DIR"), "/programs/edit.al.fnl"),
    concat!(env!("CARGO_MANIFEST_DIR"), "/programs/store.al.fnl"),
    concat!(env!("CARGO_MANIFEST_DIR"), "/programs/cli.al.fnl"),
];

const EXAMPLES: &str = concat!(env!("CARGO_MANIFEST_DIR"), "/examples.fnl");

/// Import then export gives back each file byte for byte, so a program
/// edited through the store and exported over its file changes only where
/// it was edited. `al export` ends with a newline, which `export::export`
/// leaves out.
#[tokio::test]
async fn sources_are_in_export_form() {
    for source in SOURCES {
        let text = std::fs::read_to_string(source).unwrap();
        let db = Database::open_in_memory().await.unwrap();
        let id = db.import(&text).await.unwrap();
        assert!(
            al_bootstrap::export::export(&db, id).await.unwrap() + "\n" == text,
            "{source} isn't what `al export` prints for it. Import it and export it back over the file \
             (see programs/README.md)."
        );
    }
}

/// The compiler as imported is the program the seed was compiled from: the
/// seed compiles it to the seed's own text.
#[tokio::test]
async fn the_imported_compiler_compiles_to_the_seed() {
    let db = Database::open_in_memory().await.unwrap();
    let id = db
        .import(&std::fs::read_to_string(SOURCES[0]).unwrap())
        .await
        .unwrap();
    let seed = al_bootstrap::compile::SEED;
    let body = &seed[seed.find("\n(").unwrap() + 1..];
    assert_eq!(compile(&db, id).await.unwrap() + "\n", body);
}

/// Runs Fennel source with `fennel --eval` and returns its non-empty stdout
/// lines, panicking with stderr if it fails.
fn fennel_lines(source: &str) -> Vec<String> {
    let output = Command::new("fennel")
        .args(["--eval", source])
        .output()
        .expect("fennel must be on PATH (provided by the dev shell)");
    assert!(
        output.status.success(),
        "{}",
        String::from_utf8_lossy(&output.stderr)
    );
    // `fennel --eval` prints a blank line for the last form's nil value.
    String::from_utf8(output.stdout)
        .unwrap()
        .lines()
        .filter(|l| !l.is_empty())
        .map(str::to_string)
        .collect()
}

/// The compiler's and the show program's top-level `do` start with the
/// same four definitions (see programs/README.md). Al has no library to
/// share them through, so this checks that an edit to one copy was made
/// to the other.
#[test]
fn both_programs_bind_the_same_helpers() {
    let [compiler, show, ..] = SOURCES;
    let mut lines = fennel_lines(&format!(
        r#"(local fennel (require :fennel))
(fn helpers [path]
  (let [tree (fennel.dofile path)]
    (fcollect [i 1 4]
      (let [helper (. tree.children i)]
        (.. helper.name " " (fennel.view helper {{:one-line? true}}))))))
(local compiler (helpers {compiler:?}))
(local show (helpers {show:?}))
(for [i 1 4]
  (when (not= (. compiler i) (. show i))
    (print (.. "compiler: " (. compiler i) "\nshow:     " (. show i)))))
(print (table.concat (icollect [_ h (ipairs compiler)] (h:match "^%S+")) " "))"#
    ));
    let helpers = lines.pop().unwrap();
    assert!(
        lines.is_empty(),
        "the helpers differ:\n{}",
        lines.join("\n")
    );
    assert_eq!(helpers, "map string->fennel plain-forms as-written");
}

/// Al has no library, so a helper that several programs need is copied
/// into each, under the same name. These are the shared helpers, and every
/// program that defines one defines it the same way, so an edit to one copy
/// was made to all of them. (Other names can repeat with other meanings:
/// the compiler's `spaced` compiles its children, and the show
/// program's shows them.)
const SHARED: [&str; 6] = [
    "map",
    "string->fennel",
    "plain-forms",
    "as-written",
    "label-in",
    "leaf?",
];

#[test]
fn shared_helpers_are_the_same_in_every_program() {
    let sources = SOURCES.map(|s| format!("{s:?}")).join(" ");
    let shared = SHARED.map(|s| format!("{s:?}")).join(" ");
    let mut lines = fennel_lines(&format!(
        r#"(local fennel (require :fennel))
(local seen {{}})
(each [_ name (ipairs [{shared}])] (tset seen name []))
(each [_ path (ipairs [{sources}])]
  (each [_ form (ipairs (. (fennel.dofile path) :children))]
    (let [copies (and form.name (not= form.kind :var) (. seen form.name))]
      (when copies
        (table.insert copies {{: path :text (fennel.view form {{:one-line? true}})}})))))
(each [_ name (ipairs [{shared}])]
  (let [copies (. seen name)]
    (when (< (length copies) 2) (print (.. name " is in fewer than two programs")))
    (each [_ copy (ipairs copies)]
      (when (not= copy.text (. copies 1 :text))
        (print (.. name " differs in " (. copies 1 :path) " and " copy.path))))))
(print "checked")"#
    ));
    assert_eq!(lines.pop().as_deref(), Some("checked"));
    assert!(lines.is_empty(), "{}", lines.join("\n"));
}

/// The checker accepts each program, itself included, and the program of
/// every example but the one whose kind is unknown on purpose.
#[test]
fn the_checker_accepts_the_programs_and_the_examples() {
    for source in SOURCES {
        let data = al_lib::import::read(&std::fs::read_to_string(source).unwrap()).unwrap();
        if let Err(err) = al_bootstrap::check::check(&data) {
            panic!("the checker rejects {source}: {err}");
        }
    }
    let rejected = fennel_lines(&format!(
        r#"(local fennel (require :fennel))
(local check (fennel.dofile {checker:?}))
(each [_ example (ipairs (fennel.dofile {EXAMPLES:?}))]
  (let [result (check example.program)]
    (when (not= result "") (print example.name))))
(print "checked")"#,
        checker = concat!(env!("CARGO_MANIFEST_DIR"), "/check.fnl"),
    ));
    assert_eq!(rejected, ["unknown kind", "checked"]);
}

/// Adding a node kind to the compiler is a new condition and branch in
/// compile-node's dispatch, one multi-branch if. Inserted with
/// insert-child and exported over the source, they add only their own
/// lines: none of the dispatch's lines change.
#[tokio::test]
async fn adding_an_arm_to_the_compilers_dispatch_only_adds_its_lines() {
    let before = std::fs::read_to_string(SOURCES[0]).unwrap();
    let db = Database::open_in_memory().await.unwrap();
    let root = db.import(&before).await.unwrap();

    // The body of compile-node's `let [kind]`.
    let outline = al_bootstrap::outline::outline(&db, root, None)
        .await
        .unwrap();
    let mut lines = outline.lines();
    lines
        .find(|l| l.contains("target: sym compile-node"))
        .unwrap();
    let dispatch = lines.find(|l| l.ends_with("body: if")).unwrap();
    let dispatch: i64 = dispatch.split_whitespace().next().unwrap().parse().unwrap();

    // (= kind "frob") (unknown kind), as the dispatch's first arm.
    let kind = db.insert_sym("kind").await.unwrap();
    let frob = db.insert_string("frob").await.unwrap();
    let is_frob = db.insert_op("=", &[kind, frob]).await.unwrap();
    let unknown = db.insert_sym("unknown").await.unwrap();
    let compiled = db.insert_call(unknown, &[kind]).await.unwrap();
    db.insert_child(dispatch, 1, is_frob).await.unwrap();
    db.insert_child(dispatch, 2, compiled).await.unwrap();
    let after = al_bootstrap::export::export(&db, root).await.unwrap() + "\n";

    let mut expected = vec![
        r#"{:kind "=" :children ["#,
        r#"{:kind :sym :name "kind"}"#,
        r#"{:kind :str :value "frob"}"#,
        "]}",
        "{:kind :call :children [",
        r#"{:kind :sym :name "unknown"}"#,
        r#"{:kind :sym :name "kind"}"#,
        "]}",
    ];
    expected.sort_unstable();
    assert_eq!(added_lines(&before, &after), Some(expected), "{after}");
}

/// The lines `new` adds to `old`, sorted, or `None` when `new` drops or
/// changes a line of `old`, which is when `old` isn't a subsequence of
/// `new`. A line diff of the two shows these lines as added and none as
/// removed.
fn added_lines<'a>(old: &str, new: &'a str) -> Option<Vec<&'a str>> {
    let mut old = old.lines().peekable();
    let mut added = Vec::new();
    for line in new.lines() {
        if old.peek() == Some(&line) {
            old.next();
        } else {
            added.push(line);
        }
    }
    added.sort_unstable();
    old.peek().is_none().then_some(added)
}
