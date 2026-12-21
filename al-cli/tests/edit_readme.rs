//! The commands in the "Change one of al's own programs" section of
//! docs/guide.md, run as the guide shows them: each block is pasted on its
//! own into a fresh `sh`, from a directory unrelated to the repository, and
//! must still work. The repository is a copy in a temp directory, so the
//! real sources are not edited.

use std::path::Path;
use std::process::Command;

/// The `al` command.
const AL: &str = concat!(env!("CARGO_MANIFEST_DIR"), "/../bin/al");
const GUIDE: &str = concat!(env!("CARGO_MANIFEST_DIR"), "/../docs/guide.md");

const AL_BOOTSTRAP: &str = concat!(env!("CARGO_MANIFEST_DIR"), "/../al-bootstrap");
const JUSTFILE: &str = concat!(env!("CARGO_MANIFEST_DIR"), "/../justfile");

/// The guide's blocks: the blank-line-separated chunks of its first `sh`
/// fence.
fn guide_blocks() -> Vec<String> {
    let guide = std::fs::read_to_string(GUIDE).unwrap();
    let fence = guide
        .split("```sh\n")
        .nth(1)
        .expect("the guide has an sh block")
        .split("```")
        .next()
        .unwrap();
    fence.split("\n\n").map(|b| b.to_string()).collect()
}

/// A repository laid out like this one: the justfile, the bootstrap files,
/// and `bin/al`.
fn repo_copy(root: &Path) {
    std::fs::copy(JUSTFILE, root.join("justfile")).unwrap();
    std::fs::create_dir_all(root.join("al-bootstrap/programs")).unwrap();
    for file in [
        "bootstrap.sh",
        "driver.fnl",
        "examples.fnl",
        "run-examples.fnl",
        "seed.fnl",
        "show.fnl",
        "check.fnl",
        "export.fnl",
        "outline.fnl",
        "edit.fnl",
        "store.fnl",
        "cli.fnl",
        "run-cli.fnl",
        "programs/compiler.al.fnl",
        "programs/show.al.fnl",
        "programs/check.al.fnl",
        "programs/export.al.fnl",
        "programs/outline.al.fnl",
        "programs/edit.al.fnl",
        "programs/store.al.fnl",
        "programs/cli.al.fnl",
    ] {
        std::fs::copy(
            Path::new(AL_BOOTSTRAP).join(file),
            root.join("al-bootstrap").join(file),
        )
        .unwrap();
    }
    std::fs::create_dir_all(root.join("bin")).unwrap();
    std::fs::copy(AL, root.join("bin/al")).unwrap();
}

/// Runs every block in a fresh `sh` started in `cwd`, with `env` added.
fn run_blocks(cwd: &Path, env: &[(&str, &Path)]) -> Vec<String> {
    let mut outputs = Vec::new();
    for block in guide_blocks() {
        let mut command = Command::new("sh");
        command
            .args(["-c", &block])
            .current_dir(cwd)
            .env_remove("AL_REPO");
        for (key, value) in env {
            command.env(key, value);
        }
        let output = command.output().expect("sh runs");
        assert!(
            output.status.success(),
            "block failed:\n{block}\n{}",
            String::from_utf8_lossy(&output.stderr)
        );
        outputs.push(String::from_utf8(output.stdout).unwrap());
    }
    outputs
}

/// Checks that the blocks edited the length arm's `"(length "` string,
/// wherever the import put it: the root ID the import printed is the one
/// `tree` was run on, and the line it found is the string node. The
/// reseeded compiler is the edited one compiled by itself, so it spells its
/// own length reads `(# ...)` too.
fn assert_edit_took_effect(repo: &Path, outputs: &[String]) {
    assert!(outputs[0].trim().parse::<u64>().is_ok(), "{}", outputs[0]);
    assert!(
        outputs[1].contains(r#" 1: str "(length ""#),
        "{}",
        outputs[1]
    );
    assert_eq!(outputs[1].trim().lines().count(), 1, "{}", outputs[1]);
    let compiler =
        std::fs::read_to_string(repo.join("al-bootstrap/programs/compiler.al.fnl")).unwrap();
    assert!(compiler.contains(r#"{:kind :str :value "(# "}"#));
    assert!(!compiler.contains(r#""(length ""#));
    let seed = std::fs::read_to_string(repo.join("al-bootstrap/seed.fnl")).unwrap();
    assert!(seed.contains(r#""(# ""#), "{seed}");
    assert!(seed.contains("(# node.children)"), "{seed}");
    assert!(!seed.contains("(length "), "{seed}");
    assert!(outputs.last().unwrap().contains("is current"));
}

/// Runs `al` against `db`, returning its trimmed stdout.
fn al(db: &Path, args: &[&str]) -> String {
    let output = Command::new(AL)
        .arg("--db")
        .arg(db)
        .args(args)
        .output()
        .unwrap();
    assert!(
        output.status.success(),
        "al {args:?}: {}",
        String::from_utf8_lossy(&output.stderr)
    );
    String::from_utf8(output.stdout).unwrap().trim().to_string()
}

#[test]
fn the_procedure_works_from_outside_the_repo_with_al_repo_set() {
    let dir = tempfile::tempdir().unwrap();
    let repo = dir.path().join("repo");
    std::fs::create_dir(&repo).unwrap();
    repo_copy(&repo);
    let elsewhere = dir.path().join("elsewhere");
    std::fs::create_dir(&elsewhere).unwrap();

    let outputs = run_blocks(&elsewhere, &[("AL_REPO", &repo)]);
    assert_edit_took_effect(&repo, &outputs);
}

#[test]
fn the_procedure_works_from_a_subdirectory_of_the_repo_without_al_repo() {
    let dir = tempfile::tempdir().unwrap();
    let repo = dir.path().join("repo");
    std::fs::create_dir(&repo).unwrap();
    repo_copy(&repo);
    let git = Command::new("git")
        .args(["init", "-q"])
        .current_dir(&repo)
        .status()
        .unwrap();
    assert!(git.success());
    let subdirectory = repo.join("al-bootstrap/programs");

    let outputs = run_blocks(&subdirectory, &[]);
    assert_edit_took_effect(&repo, &outputs);
}

#[test]
fn the_procedure_edits_the_same_node_after_a_node_is_added_to_the_compiler() {
    let dir = tempfile::tempdir().unwrap();
    let repo = dir.path().join("repo");
    std::fs::create_dir(&repo).unwrap();
    repo_copy(&repo);

    // Add (local unused 7) at the front of the compiler's top-level do,
    // through the CLI, which shifts every ID the guide used to hard-code.
    let compiler = repo.join("al-bootstrap/programs/compiler.al.fnl");
    let db = dir.path().join("shift.db");
    let root = al(&db, &["import", compiler.to_str().unwrap()]);
    let seven = al(&db, &["insert-literal", "7"]);
    let unused = al(&db, &["insert-local", "unused", &seven]);
    al(&db, &["insert-child", &root, "1", &unused]);
    std::fs::write(&compiler, al(&db, &["export", &root]) + "\n").unwrap();

    let elsewhere = dir.path().join("elsewhere");
    std::fs::create_dir(&elsewhere).unwrap();
    let outputs = run_blocks(&elsewhere, &[("AL_REPO", &repo)]);

    assert_ne!(outputs[0].trim(), "420", "the import shifted the root ID");
    assert_edit_took_effect(&repo, &outputs);
    let edited = std::fs::read_to_string(&compiler).unwrap();
    assert!(edited.contains("unused"), "the added node is still there");
    assert!(!edited.contains(r#""(length ""#));
}
