//! The commands in the "Editing a program" section of
//! al-bootstrap/programs/README.md, run as the README shows them: each block
//! is pasted on its own into a fresh `sh`, from a directory unrelated to the
//! repository, and must still work. The repository is a copy in a temp
//! directory, so the real sources are not edited. Only `cargo build` is
//! replaced, by a stub, because the test binary is already built.

use std::os::unix::fs::{PermissionsExt, symlink};
use std::path::{Path, PathBuf};
use std::process::Command;

/// The `al` command, the Al CLI, and the Rust binary it hands the commands
/// it doesn't handle yet to.
const AL: &str = concat!(env!("CARGO_MANIFEST_DIR"), "/../bin/al");
const AL_RUST: &str = env!("CARGO_BIN_EXE_al-rust");

const AL_BOOTSTRAP: &str = concat!(env!("CARGO_MANIFEST_DIR"), "/../al-bootstrap");
const JUSTFILE: &str = concat!(env!("CARGO_MANIFEST_DIR"), "/../justfile");

/// The README's blocks: the blank-line-separated chunks of its first `sh`
/// fence.
fn readme_blocks() -> Vec<String> {
    let readme =
        std::fs::read_to_string(Path::new(AL_BOOTSTRAP).join("programs/README.md")).unwrap();
    let fence = readme
        .split("```sh\n")
        .nth(1)
        .expect("README has an sh block")
        .split("```")
        .next()
        .unwrap();
    fence.split("\n\n").map(|b| b.to_string()).collect()
}

/// A repository laid out like this one: the justfile, the bootstrap files,
/// a Cargo.toml for `--manifest-path`, `bin/al`, and `target/debug/al-rust`.
fn repo_copy(root: &Path) {
    std::fs::copy(JUSTFILE, root.join("justfile")).unwrap();
    std::fs::write(root.join("Cargo.toml"), "").unwrap();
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
    std::fs::create_dir_all(root.join("target/debug")).unwrap();
    symlink(AL_RUST, root.join("target/debug/al-rust")).unwrap();
}

/// A directory of stub commands for PATH: `cargo build` succeeds, and given
/// `--manifest-path` only if it is an absolute path to an existing file.
fn stub_bin(dir: &Path) -> PathBuf {
    let bin = dir.join("bin");
    std::fs::create_dir(&bin).unwrap();
    let cargo = bin.join("cargo");
    std::fs::write(
        &cargo,
        "#!/bin/sh\n[ \"$1\" = build ] || exit 1\n\
         [ \"$2\" = --manifest-path ] || exit 0\n\
         [ -f \"$3\" ] && case \"$3\" in /*) ;; *) exit 1 ;; esac\n",
    )
    .unwrap();
    std::fs::set_permissions(&cargo, std::fs::Permissions::from_mode(0o755)).unwrap();
    bin
}

/// Runs every block in a fresh `sh` started in `cwd`, with `env` added.
fn run_blocks(cwd: &Path, bin: &Path, env: &[(&str, &Path)]) -> Vec<String> {
    let path = format!("{}:{}", bin.display(), std::env::var("PATH").unwrap());
    let mut outputs = Vec::new();
    for block in readme_blocks() {
        let mut command = Command::new("sh");
        command
            .args(["-c", &block])
            .current_dir(cwd)
            .env("PATH", &path)
            .env_remove("CARGO_TARGET_DIR")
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
    assert!(outputs[1].trim().parse::<u64>().is_ok(), "{}", outputs[1]);
    assert!(
        outputs[2].contains(r#" 1: str "(length ""#),
        "{}",
        outputs[2]
    );
    assert_eq!(outputs[2].trim().lines().count(), 1, "{}", outputs[2]);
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
        .env("AL_RUST", AL_RUST)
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
    let bin = stub_bin(dir.path());
    let elsewhere = dir.path().join("elsewhere");
    std::fs::create_dir(&elsewhere).unwrap();

    let outputs = run_blocks(&elsewhere, &bin, &[("AL_REPO", &repo)]);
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
    let bin = stub_bin(dir.path());
    let subdirectory = repo.join("al-bootstrap/programs");

    let outputs = run_blocks(&subdirectory, &bin, &[]);
    assert_edit_took_effect(&repo, &outputs);
}

#[test]
fn the_procedure_edits_the_same_node_after_a_node_is_added_to_the_compiler() {
    let dir = tempfile::tempdir().unwrap();
    let repo = dir.path().join("repo");
    std::fs::create_dir(&repo).unwrap();
    repo_copy(&repo);

    // Add (local unused 7) at the front of the compiler's top-level do,
    // through the CLI, which shifts every ID the README used to hard-code.
    let compiler = repo.join("al-bootstrap/programs/compiler.al.fnl");
    let db = dir.path().join("shift.db");
    let root = al(&db, &["import", compiler.to_str().unwrap()]);
    let seven = al(&db, &["insert-literal", "7"]);
    let unused = al(&db, &["insert-local", "unused", &seven]);
    al(&db, &["insert-child", &root, "1", &unused]);
    std::fs::write(&compiler, al(&db, &["export", &root]) + "\n").unwrap();

    let bin = stub_bin(dir.path());
    let elsewhere = dir.path().join("elsewhere");
    std::fs::create_dir(&elsewhere).unwrap();
    let outputs = run_blocks(&elsewhere, &bin, &[("AL_REPO", &repo)]);

    assert_ne!(outputs[1].trim(), "420", "the import shifted the root ID");
    assert_edit_took_effect(&repo, &outputs);
    let edited = std::fs::read_to_string(&compiler).unwrap();
    assert!(edited.contains("unused"), "the added node is still there");
    assert!(!edited.contains(r#""(length ""#));
}
