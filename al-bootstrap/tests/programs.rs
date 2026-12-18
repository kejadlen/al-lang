//! The checked-in program sources, programs/*.al.fnl: each is exactly what
//! `al export` prints for it, and the two programs bind the same helpers.

use std::process::Command;

use al_bootstrap::compile::compile;
use al_lib::db::Database;

const SOURCES: [&str; 2] = [
    concat!(env!("CARGO_MANIFEST_DIR"), "/programs/compiler.al.fnl"),
    concat!(env!("CARGO_MANIFEST_DIR"), "/programs/show.al.fnl"),
];

/// Import then export gives back each file byte for byte, so a program
/// edited through the store and exported over its file changes only where
/// it was edited. `al export` ends with a newline, which `Database::export`
/// leaves out.
#[tokio::test]
async fn sources_are_in_export_form() {
    for source in SOURCES {
        let text = std::fs::read_to_string(source).unwrap();
        let db = Database::open_in_memory().await.unwrap();
        let id = db.import(&text).await.unwrap();
        assert!(
            db.export(id).await.unwrap() + "\n" == text,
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

/// Each program's top-level let starts with the same six helpers (see
/// programs/README.md). Al has no library to share them through, so this
/// checks that an edit to one copy was made to the other.
#[test]
fn both_programs_bind_the_same_helpers() {
    let [compiler, show] = SOURCES;
    let source = format!(
        r#"(local fennel (require :fennel))
(fn helpers [path]
  (let [tree (fennel.dofile path)]
    (fcollect [i 1 6]
      (.. (. tree.names i) " " (fennel.view (. tree.children i) {{:one-line? true}})))))
(local compiler (helpers {compiler:?}))
(local show (helpers {show:?}))
(for [i 1 6]
  (when (not= (. compiler i) (. show i))
    (print (.. "compiler: " (. compiler i) "\nshow:     " (. show i)))))
(print (table.concat (icollect [_ h (ipairs compiler)] (h:match "^%S+")) " "))"#
    );
    let output = Command::new("fennel")
        .args(["--eval", &source])
        .output()
        .expect("fennel must be on PATH (provided by the dev shell)");
    assert!(
        output.status.success(),
        "{}",
        String::from_utf8_lossy(&output.stderr)
    );
    // `fennel --eval` prints a blank line for the last form's nil value.
    let stdout = String::from_utf8(output.stdout).unwrap();
    let mut lines: Vec<&str> = stdout.lines().filter(|l| !l.is_empty()).collect();
    let helpers = lines.pop().unwrap();
    assert!(
        lines.is_empty(),
        "the helpers differ:\n{}",
        lines.join("\n")
    );
    assert_eq!(helpers, "range-map map join-from join cat member");
}

/// Adding a node kind to the compiler wraps compile-node's dispatch, a
/// chain of ifs most of the file long, in a new if as its else branch.
/// Exported over the source, that adds only the new if's lines: the
/// dispatch's own lines, including the `]}` that close it, are unchanged.
#[tokio::test]
async fn wrapping_the_compilers_dispatch_only_adds_the_new_nodes_lines() {
    let before = std::fs::read_to_string(SOURCES[0]).unwrap();
    let db = Database::open_in_memory().await.unwrap();
    let root = db.import(&before).await.unwrap();

    // The body of compile-node's `let [kind]`.
    let outline = db.outline(root, None).await.unwrap();
    let mut lines = outline.lines();
    lines.find(|l| l.contains("compile-node: fn")).unwrap();
    let dispatch = lines.find(|l| l.ends_with("body: if")).unwrap();
    let dispatch: i64 = dispatch.split_whitespace().next().unwrap().parse().unwrap();
    let [(parent, position)] = db.parents(dispatch).await.unwrap()[..] else {
        panic!("the dispatch has one parent");
    };

    // (if (== kind "frob") (unknown kind) <dispatch>)
    let kind = db.insert_variable("kind").await.unwrap();
    let frob = db.insert_string("frob").await.unwrap();
    let is_frob = db.insert_operation("==", &[kind, frob]).await.unwrap();
    let unknown = db.insert_variable("unknown").await.unwrap();
    let compiled = db.insert_call(unknown, &[kind]).await.unwrap();
    let wrapper = db.insert_if(is_frob, compiled, dispatch).await.unwrap();
    db.set_child(parent, position, wrapper).await.unwrap();
    let after = db.export(root).await.unwrap() + "\n";

    let mut expected = vec![
        "{:kind :if :children [",
        r#"{:kind :op :op "==" :children ["#,
        r#"{:kind :var :name "kind"}"#,
        r#"{:kind :str :value "frob"}"#,
        "]}",
        "{:kind :call :children [",
        r#"{:kind :var :name "unknown"}"#,
        r#"{:kind :var :name "kind"}"#,
        "]}",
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
