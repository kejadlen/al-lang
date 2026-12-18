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

/// Each program's top-level let starts with the same five helpers (see
/// programs/README.md). Al has no library to share them through, so this
/// checks that an edit to one copy was made to the other.
#[test]
fn both_programs_bind_the_same_helpers() {
    let [compiler, show] = SOURCES;
    let source = format!(
        r#"(local fennel (require :fennel))
(fn helpers [path]
  (let [tree (fennel.dofile path)]
    (fcollect [i 1 5]
      (.. (. tree.names i) " " (fennel.view (. tree.children i) {{:one-line? true}})))))
(local compiler (helpers {compiler:?}))
(local show (helpers {show:?}))
(for [i 1 5]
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
    assert_eq!(helpers, "range-map map join-from join cat");
}
