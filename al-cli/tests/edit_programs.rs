//! The edit procedure in al-bootstrap/programs/README.md, on a copy of
//! al-bootstrap: import a program, edit it with the `al` commands, export it
//! over its source, regenerate, and bootstrap. `just bootstrap` and
//! `just reseed` run the same bootstrap.sh commands after `cargo build`.

use std::io::Write;
use std::path::{Path, PathBuf};
use std::process::{Command, Output, Stdio};

/// The `al` command, the Al CLI, and the Rust binary it hands the commands
/// it doesn't handle yet to.
const AL: &str = concat!(env!("CARGO_MANIFEST_DIR"), "/../bin/al");
const AL_RUST: &str = env!("CARGO_BIN_EXE_al-rust");

const AL_BOOTSTRAP: &str = concat!(env!("CARGO_MANIFEST_DIR"), "/../al-bootstrap");

struct Copy {
    dir: tempfile::TempDir,
}

impl Copy {
    /// A temp directory laid out like al-bootstrap, with its programs and
    /// their generated Fennel.
    fn new() -> Self {
        let dir = tempfile::tempdir().unwrap();
        std::fs::create_dir(dir.path().join("programs")).unwrap();
        for file in [
            "programs/compiler.al.fnl",
            "programs/show.al.fnl",
            "programs/check.al.fnl",
            "programs/export.al.fnl",
            "programs/outline.al.fnl",
            "programs/edit.al.fnl",
            "programs/store.al.fnl",
            "programs/cli.al.fnl",
            "seed.fnl",
            "show.fnl",
            "check.fnl",
            "export.fnl",
            "outline.fnl",
            "edit.fnl",
            "store.fnl",
            "cli.fnl",
        ] {
            std::fs::copy(Path::new(AL_BOOTSTRAP).join(file), dir.path().join(file)).unwrap();
        }
        Self { dir }
    }

    fn path(&self, name: &str) -> PathBuf {
        self.dir.path().join(name)
    }

    fn read(&self, name: &str) -> String {
        std::fs::read_to_string(self.path(name)).unwrap()
    }

    /// Runs `al --db DIR/edit.db args...` with `stdin`, returning stdout
    /// without its final newline. It must succeed.
    fn al_with_input(&self, args: &[&str], stdin: &str) -> String {
        let mut child = Command::new(AL)
            .env("AL_RUST", AL_RUST)
            .arg("--db")
            .arg(self.path("edit.db"))
            .args(args)
            .stdin(Stdio::piped())
            .stdout(Stdio::piped())
            .stderr(Stdio::piped())
            .spawn()
            .unwrap();
        child
            .stdin
            .take()
            .unwrap()
            .write_all(stdin.as_bytes())
            .unwrap();
        let output = child.wait_with_output().unwrap();
        assert!(
            output.status.success(),
            "al {args:?}: {}",
            String::from_utf8_lossy(&output.stderr)
        );
        let out = String::from_utf8(output.stdout).unwrap();
        out.strip_suffix('\n').unwrap_or(&out).to_string()
    }

    fn al(&self, args: &[&str]) -> String {
        self.al_with_input(args, "")
    }

    /// The ID of the one node under `root` whose `al tree` line contains
    /// `text`, as found with grep.
    fn find(&self, root: &str, text: &str) -> String {
        let tree = self.al(&["tree", root]);
        let lines: Vec<&str> = tree.lines().filter(|l| l.contains(text)).collect();
        assert_eq!(lines.len(), 1, "{text}: {lines:?}");
        lines[0].split_whitespace().next().unwrap().to_string()
    }

    /// `bootstrap.sh COMMAND AL DIR DIR/out args...`.
    fn script(&self, command: &str, args: &[&Path]) -> Output {
        Command::new(Path::new(AL_BOOTSTRAP).join("bootstrap.sh"))
            .env("AL_RUST", AL_RUST)
            .arg(command)
            .arg(AL)
            .arg(self.dir.path())
            .arg(self.path("out"))
            .args(args)
            .output()
            .expect("bootstrap.sh runs under bash and fennel from the dev shell")
    }

    fn bootstrap(&self) -> Output {
        self.script("bootstrap", &[])
    }

    /// Runs the compiled program DIR/`program` on `tree` with driver.fnl and
    /// returns its output. It must succeed.
    fn drive(&self, program: &str, tree: &str) -> String {
        let path = self.path("tree.fnl");
        std::fs::write(&path, tree).unwrap();
        let output = Command::new("fennel")
            .arg(Path::new(AL_BOOTSTRAP).join("driver.fnl"))
            .arg(self.path(program))
            .arg(&path)
            .output()
            .expect("fennel must be on PATH (provided by the dev shell)");
        assert!(output.status.success(), "{}", stderr(&output));
        String::from_utf8(output.stdout).unwrap()
    }
}

fn stderr(output: &Output) -> String {
    String::from_utf8_lossy(&output.stderr).into_owned()
}

/// The lines of `a` and of `b` between the lines they start and end with in
/// common: what an edit replaced, and with what.
fn changed_region<'a>(a: &'a str, b: &'a str) -> (Vec<&'a str>, Vec<&'a str>) {
    let (a, b): (Vec<&str>, Vec<&str>) = (a.lines().collect(), b.lines().collect());
    let prefix = a.iter().zip(&b).take_while(|(x, y)| x == y).count();
    let suffix = a[prefix..]
        .iter()
        .rev()
        .zip(b[prefix..].iter().rev())
        .take_while(|(x, y)| x == y)
        .count();
    (
        a[prefix..a.len() - suffix].to_vec(),
        b[prefix..b.len() - suffix].to_vec(),
    )
}

#[test]
fn the_checked_in_programs_bootstrap() {
    let copy = Copy::new();
    let output = copy.bootstrap();
    assert!(output.status.success(), "{}", stderr(&output));
    let out = String::from_utf8(output.stdout).unwrap();
    assert!(out.contains("are identical"), "{out}");
    assert!(out.contains("is current"), "{out}");
}

#[test]
fn edit_programs_through_the_store_then_reseed() {
    let copy = Copy::new();
    let compiler_before = copy.read("programs/compiler.al.fnl");
    let show_before = copy.read("programs/show.al.fnl");

    // The compiler: print length as (# x), as show does, with set-value.
    let compiler = copy.al(&[
        "import",
        copy.path("programs/compiler.al.fnl").to_str().unwrap(),
    ]);
    let length = copy.find(&compiler, r#"str "(length ""#);
    copy.al(&["set-value", &length, "(# "]);
    let exported = copy.al(&["export", &compiler]) + "\n";
    std::fs::write(copy.path("programs/compiler.al.fnl"), &exported).unwrap();

    // The show program: show length as (length x), as the compiler did, by
    // putting an imported subtree in place of the "(# " string with
    // set-child.
    let show = copy.al(&[
        "import",
        copy.path("programs/show.al.fnl").to_str().unwrap(),
    ]);
    let hash = copy.find(&show, r#"str "(# ""#);
    let parents = copy.al(&["parents", &hash]);
    let [parent, position] = parents.split(' ').collect::<Vec<_>>()[..] else {
        panic!("one parent: {parents}");
    };
    let head = copy.al_with_input(
        &["import", "-"],
        r#"{:kind ".." :children [{:kind :str :value "(len"} {:kind :str :value "gth "}]}"#,
    );
    copy.al(&["set-child", parent, position, &head]);
    let exported = copy.al(&["export", &show]) + "\n";
    std::fs::write(copy.path("programs/show.al.fnl"), &exported).unwrap();

    // Each source changed only where it was edited.
    let compiler_after = copy.read("programs/compiler.al.fnl");
    let (old, new) = changed_region(&compiler_before, &compiler_after);
    assert_eq!(old.len(), 1, "{old:?}");
    assert_eq!(old[0].replace(r#""(length ""#, r#""(# ""#), new.join("\n"));
    let show_after = copy.read("programs/show.al.fnl");
    let (old, new) = changed_region(&show_before, &show_after);
    assert_eq!(old.len(), 1, "{old:?}");
    assert!(old[0].contains(r#"{:kind :str :value "(# "}"#), "{old:?}");
    assert_eq!(new.len(), 4, "{new:?}");
    assert!(new[0].contains(r#"{:kind ".." :children ["#), "{new:?}");

    // The generated files are now stale.
    let stale = copy.bootstrap();
    assert!(!stale.status.success());
    let err = stderr(&stale);
    assert!(err.contains("seed.fnl is stale"), "{err}");
    assert!(err.contains("Run `just reseed`"), "{err}");

    // `just reseed`, then `just bootstrap`.
    let seed = copy.path("seed.fnl");
    let reseed = copy.script("regenerate", &[&seed]);
    assert!(reseed.status.success(), "{}", stderr(&reseed));
    let fresh = copy.bootstrap();
    assert!(fresh.status.success(), "{}", stderr(&fresh));

    // The fixed point is the edited compiler compiled by itself, so its own
    // length reads are (# ...) too.
    let seed = copy.read("seed.fnl");
    assert!(seed.contains(r#""(# ""#), "{seed}");
    assert!(seed.contains("(# node.children)"), "{seed}");
    assert!(!seed.contains("(length "), "{seed}");
    assert!(seed.contains("al-bootstrap/programs/compiler.al.fnl"));
    let show_fnl = copy.read("show.fnl");
    assert!(show_fnl.contains("al-bootstrap/programs/show.al.fnl"));

    // The regenerated seed compiles length as (# x), and the regenerated
    // show program shows it as (length x).
    let tree = "{:kind :length :children [{:kind :list :children [{:kind :int :value 1}]}]}";
    assert_eq!(copy.drive("seed.fnl", tree), "(# [1])\n");
    assert_eq!(copy.drive("show.fnl", tree), "(length [1])\n");
}

#[test]
fn bootstrap_fails_clearly_on_a_source_that_does_not_import() {
    let copy = Copy::new();
    std::fs::write(copy.path("programs/show.al.fnl"), "{:kind :int :value}\n").unwrap();
    let output = copy.bootstrap();
    assert!(!output.status.success());
    let err = stderr(&output);
    assert!(err.contains("couldn't import"), "{err}");
    assert!(err.contains("show.al.fnl"), "{err}");
}
