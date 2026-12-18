//! The bootstrap end to end: build the compiler, run each stage through
//! driver.fnl, and check what stage 2 produces.

use std::path::{Path, PathBuf};
use std::process::Command;

use al_bootstrap::compiler::compiler;
use al_bootstrap::expr::*;
use al_lib::db::Database;

const DRIVER: &str = concat!(env!("CARGO_MANIFEST_DIR"), "/driver.fnl");

/// `fennel driver.fnl compiler tree`, returning stdout or panicking with
/// stderr.
fn drive(compiler: &Path, tree: &Path) -> String {
    let output = Command::new("fennel")
        .args([DRIVER.as_ref(), compiler.as_os_str(), tree.as_os_str()])
        .output()
        .expect("fennel must be on PATH (provided by the dev shell)");
    assert!(
        output.status.success(),
        "driver failed on {}: {}",
        tree.display(),
        String::from_utf8_lossy(&output.stderr)
    );
    String::from_utf8(output.stdout).unwrap()
}

/// Runs Fennel source with `fennel --eval`: stdout, or stderr on failure.
fn eval(source: &str) -> Result<String, String> {
    let output = Command::new("fennel")
        .args(["--eval", source])
        .output()
        .expect("fennel must be on PATH (provided by the dev shell)");
    if output.status.success() {
        Ok(String::from_utf8(output.stdout).unwrap())
    } else {
        Err(String::from_utf8_lossy(&output.stderr).into_owned())
    }
}

struct Bootstrap {
    dir: tempfile::TempDir,
    db: Database,
}

impl Bootstrap {
    /// Builds the compiler and writes stage1, compiler, stage2, and stage3,
    /// following the commands in the bootstrap design's Interactions section.
    async fn run() -> Self {
        let dir = tempfile::tempdir().unwrap();
        let db = Database::open_in_memory().await.unwrap();
        let id = compiler().insert(&db).await.unwrap();
        let b = Self { dir, db };
        std::fs::write(b.path("stage1.fnl"), b.db.compile(id).await.unwrap() + "\n").unwrap();
        std::fs::write(b.path("compiler.fnl"), b.db.export(id).await.unwrap()).unwrap();
        for (compiler, out) in [("stage1", "stage2"), ("stage2", "stage3")] {
            let source = drive(&b.path(&format!("{compiler}.fnl")), &b.path("compiler.fnl"));
            std::fs::write(b.path(&format!("{out}.fnl")), source).unwrap();
        }
        b
    }

    fn path(&self, name: &str) -> PathBuf {
        self.dir.path().join(name)
    }

    fn read(&self, name: &str) -> String {
        std::fs::read_to_string(self.path(name)).unwrap()
    }

    /// Compiles `tree` (Fennel table source) with stage 2.
    fn stage2(&self, tree: &str) -> String {
        let path = self.path("tree.fnl");
        std::fs::write(&path, tree).unwrap();
        drive(&self.path("stage2.fnl"), &path)
    }
}

#[tokio::test]
async fn stage2_and_stage3_are_identical() {
    let b = Bootstrap::run().await;
    assert_eq!(b.read("stage2.fnl"), b.read("stage3.fnl"));
    // Stronger than the fixed point: the Al compiler emits exactly what
    // stage 0 does, so stage 1 already equals stage 2.
    assert_eq!(b.read("stage1.fnl"), b.read("stage2.fnl"));
}

struct Example {
    name: &'static str,
    program: Expr,
    /// Fennel source for the argument the program is applied to, for a
    /// program whose value is a function.
    apply_to: Option<&'static str>,
    expected: &'static str,
}

fn examples() -> Vec<Example> {
    let fact = func(
        &["n"],
        if_(
            op("==", var("n"), int(0)),
            int(1),
            op("*", var("n"), app("fact", vec![op("-", var("n"), int(1))])),
        ),
    );
    let sum = func(
        &["i"],
        if_(
            op(">", var("i"), length(var("xs"))),
            int(0),
            op(
                "+",
                index(var("xs"), var("i")),
                app("sum", vec![op("+", var("i"), int(1))]),
            ),
        ),
    );
    vec![
        Example {
            name: "arithmetic",
            // (- (* (+ 1 2) 4) (/ -7 2)) is 12 - -4.
            program: op(
                "-",
                op("*", op("+", int(1), int(2)), int(4)),
                op("/", int(-7), int(2)),
            ),
            apply_to: None,
            expected: "16",
        },
        Example {
            name: "comparisons and if",
            program: if_(
                op("<=", int(3), int(4)),
                if_(
                    op("!=", int(1), int(2)),
                    op(">=", int(2), int(2)),
                    boolean(false),
                ),
                boolean(true),
            ),
            apply_to: None,
            expected: "true",
        },
        Example {
            name: "factorial",
            program: let_(vec![("fact", fact)], app("fact", vec![int(10)])),
            apply_to: None,
            expected: "3628800",
        },
        Example {
            name: "functions as values",
            // A function argument, a call on a non-variable callee, a
            // zero-parameter function, and two names in one let.
            program: let_(
                vec![
                    (
                        "twice",
                        func(&["f", "x"], app("f", vec![app("f", vec![var("x")])])),
                    ),
                    ("seven", func(&[], int(7))),
                ],
                app(
                    "twice",
                    vec![
                        func(&["y"], op("*", var("y"), call(var("seven"), vec![]))),
                        int(2),
                    ],
                ),
            ),
            apply_to: None,
            expected: "98",
        },
        Example {
            name: "strings",
            program: str_cat(
                string("say \"hi\"\\\n\t"),
                str_cat(
                    int_to_string(int(-42)),
                    string_to_fennel(string("a\"b\\c\nd")),
                ),
            ),
            apply_to: None,
            expected: "say \"hi\"\\\n\t-42\"a\\\"b\\\\c\\nd\"",
        },
        Example {
            name: "lists",
            // Sums (++ [1 2] [3]) and adds the length of an empty list.
            program: let_(
                vec![
                    ("xs", concat(list(vec![int(1), int(2)]), list(vec![int(3)]))),
                    ("sum", sum),
                ],
                op("+", app("sum", vec![int(1)]), length(list(vec![]))),
            ),
            apply_to: None,
            expected: "6",
        },
        Example {
            name: "fields",
            program: func(
                &["t"],
                str_cat(
                    field(var("t"), "kind"),
                    int_to_string(length(field(var("t"), "children"))),
                ),
            ),
            apply_to: Some("{:kind \"op\" :children [1 2]}"),
            expected: "op2",
        },
    ]
}

#[tokio::test]
async fn stage2_compiles_the_examples_like_stage0() {
    let b = Bootstrap::run().await;
    for example in examples() {
        let id = example.program.insert(&b.db).await.unwrap();
        let stage0 = b.db.compile(id).await.unwrap();
        let stage2 = b.stage2(&b.db.export(id).await.unwrap());
        assert_eq!(stage2, format!("{stage0}\n"), "{}", example.name);

        let value = |source: &str| {
            let source = match example.apply_to {
                Some(arg) => format!("({source} {arg})"),
                None => source.to_string(),
            };
            eval(&source).unwrap_or_else(|err| panic!("{}: {err}", example.name))
        };
        let stage2_value = value(&stage2);
        assert_eq!(stage2_value, value(&stage0), "{}", example.name);
        assert_eq!(
            stage2_value.strip_suffix('\n'),
            Some(example.expected),
            "{}",
            example.name
        );
    }
}

#[tokio::test]
async fn unknown_kinds_fail_when_loaded() {
    let b = Bootstrap::run().await;
    for (tree, symbol_arg) in [
        ("{:kind :bogus}", "\"bogus\""),
        (
            "{:kind :strop :op \"upcase\" :children [{:kind :str :value \"a\"}]}",
            "\"strop upcase\"",
        ),
    ] {
        let source = b.stage2(tree);
        assert_eq!(source, format!("(unknown-node-kind {symbol_arg})\n"));
        let err = eval(&source).unwrap_err();
        assert!(err.contains("unknown-node-kind"), "{err}");
    }
}
