//! Files and databases from before the Fennel subset are refused, not read
//! with a changed meaning.
//!
//! The fixtures were made with the `al` of the store-native goal
//! (revision wuzvkmsn), whose `fn`, `let`, and `var` were Al's own: a let
//! whose names all saw each other, and a var that was a reference. Its
//! commands built (let [answer 42 nothing [] seven (fn [x] 7)] (# [])):
//!
//! ```sh
//! al --db old.db insert-literal 42          # 1
//! al --db old.db insert-list                # 2
//! al --db old.db insert-literal 7           # 3
//! al --db old.db insert-function --body 3 x # 4
//! al --db old.db insert-list                # 5
//! al --db old.db insert-length 5            # 6
//! al --db old.db insert-let --body 6 answer=1 nothing=2 seven=4  # 7
//! al --db old.db export 7 > store-native.al.fnl
//! ```
//!
//! `fixtures/store-native.db` is old.db after sqlite3's
//! `PRAGMA page_size=512; VACUUM;`, which shrinks it to 16 KB and keeps its
//! tables, rows, and user_version of 0. Every kind in the tree is a kind
//! this al also has, so only the header and the schema version keep them
//! out.

use std::process::{Command, Output};

const OLD_EXPORT: &str = concat!(
    env!("CARGO_MANIFEST_DIR"),
    "/tests/fixtures/store-native.al.fnl"
);
const OLD_DB: &str = concat!(
    env!("CARGO_MANIFEST_DIR"),
    "/tests/fixtures/store-native.db"
);

fn al(db: &str, args: &[&str]) -> Output {
    Command::new(env!("CARGO_BIN_EXE_al"))
        .args(["--db", db])
        .args(args)
        .output()
        .unwrap()
}

fn al_err(db: &str, args: &[&str]) -> String {
    let output = al(db, args);
    assert!(!output.status.success(), "al {args:?} succeeded");
    String::from_utf8(output.stderr).unwrap()
}

fn al_ok(db: &str, args: &[&str]) -> String {
    let output = al(db, args);
    assert!(
        output.status.success(),
        "al {args:?}: {}",
        String::from_utf8_lossy(&output.stderr)
    );
    String::from_utf8(output.stdout)
        .unwrap()
        .trim_end()
        .to_string()
}

#[test]
fn an_export_from_before_the_fennel_subset_is_refused() {
    let dir = tempfile::tempdir().unwrap();
    let db = dir.path().join("new.db");
    let db = db.to_str().unwrap();

    let err = al_err(db, &["import", OLD_EXPORT]);
    assert!(
        err.contains(&format!("couldn't import {OLD_EXPORT}")),
        "{err}"
    );
    assert!(
        err.contains(
            "so it isn't an `al export` file, and `al import` reads only those, not Fennel source"
        ) && err.contains(
            "If it's an export from before the Fennel subset, this al can't load it, because"
        ),
        "{err}"
    );
    assert!(err.contains(al_lib::import::HEADER), "{err}");
    // Nothing was inserted.
    assert_eq!(al_ok(db, &["insert-nil"]), "1");

    // The header is all that stops it: with one, the old tree loads as a
    // Fennel let, which binds its names in order rather than all at once.
    let old = std::fs::read_to_string(OLD_EXPORT).unwrap();
    let ported = dir.path().join("ported.al.fnl");
    std::fs::write(&ported, format!("{}\n{old}", al_lib::import::HEADER)).unwrap();
    let root = al_ok(db, &["import", ported.to_str().unwrap()]);
    assert_eq!(
        al_ok(db, &["show", &root]),
        "(let [answer 42 nothing [] seven (fn [x] 7)] (# []))"
    );
}

#[test]
fn an_old_var_reference_says_a_reference_is_now_a_sym() {
    let dir = tempfile::tempdir().unwrap();
    let db = dir.path().join("new.db");
    let db = db.to_str().unwrap();
    let file = dir.path().join("var.al.fnl");
    std::fs::write(
        &file,
        format!(
            "{}\n{{:kind :fn :params [\"x\"] :children [{{:kind :var :name \"x\"}}]}}\n",
            al_lib::import::HEADER
        ),
    )
    .unwrap();
    let err = al_err(db, &["import", file.to_str().unwrap()]);
    assert!(
        err.contains("line 2, column 44: a :var declares a variable"),
        "{err}"
    );
    assert!(
        err.contains(
            "Al's old var, a reference with no value, is now a sym: {:kind :sym :name \"x\"}"
        ),
        "{err}"
    );
}

#[test]
fn a_database_from_before_the_fennel_subset_is_refused_up_front() {
    let dir = tempfile::tempdir().unwrap();
    let db = dir.path().join("old.db");
    std::fs::copy(OLD_DB, &db).unwrap();
    let db = db.to_str().unwrap();
    let before = std::fs::read(db).unwrap();

    // Entity 7 is the old let, in the old `lets` table, which has the name
    // this al gives its own let's table.
    for args in [
        &["tree", "7"][..],
        &["export", "7"][..],
        &["show", "7"][..],
        &["insert-literal", "1"][..],
        &["import", OLD_EXPORT][..],
    ] {
        let err = al_err(db, args);
        assert!(
            err.contains(&format!("couldn't open {db}")),
            "{args:?}: {err}"
        );
        assert!(
            err.contains("this database was made by an al from before the Fennel subset, which this al doesn't support"),
            "{args:?}: {err}"
        );
        assert!(
            err.contains("export each program with the older al that made it"),
            "{args:?}: {err}"
        );
    }
    // Opening it changed nothing: no new tables, no schema version.
    assert_eq!(std::fs::read(db).unwrap(), before);
}

#[test]
fn a_new_database_opens_again() {
    let dir = tempfile::tempdir().unwrap();
    let db = dir.path().join("new.db");
    let db = db.to_str().unwrap();
    let one = al_ok(db, &["insert-literal", "1"]);
    assert_eq!(
        al_ok(db, &["export", &one]).lines().last(),
        Some("{:kind :int :value 1}")
    );
}

#[test]
fn fennel_source_is_refused_as_not_an_export() {
    let dir = tempfile::tempdir().unwrap();
    let db = dir.path().join("new.db");
    let db = db.to_str().unwrap();
    let file = dir.path().join("plain.fnl");
    std::fs::write(&file, "(+ 1 2)\n").unwrap();
    let err = al_err(db, &["import", file.to_str().unwrap()]);
    assert!(
        err.contains(
            "so it isn't an `al export` file, and `al import` reads only those, not Fennel source"
        ),
        "{err}"
    );
    assert!(err.contains(al_lib::import::HEADER), "{err}");
    assert_eq!(al_ok(db, &["insert-nil"]), "1");
}
