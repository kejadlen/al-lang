//! Run a compiled Al program on an exported tree under `fennel`.
//!
//! `al compile` and `al show` both work this way: [`apply`] hands `fennel`
//! one program on stdin that loads the compiled program (embedded in the
//! binary) and applies it to the tree. Nothing is read from disk, so it
//! works from any directory, and stdin has no per-argument size limit for a
//! large tree.

use std::io::{ErrorKind, Write};
use std::process::{Command, Stdio};

#[derive(Debug, thiserror::Error)]
pub enum Error {
    #[error(transparent)]
    Db(#[from] al_lib::db::Error),
    /// `fennel` isn't on PATH; the field is what it was needed for, such as
    /// "compile".
    #[error(
        "`fennel` is required to {0}, and it isn't on PATH. Install Fennel (https://fennel-lang.org), or run in the dev shell (`nix develop`)."
    )]
    FennelMissing(&'static str),
    /// The tree has a Fennel-form node kind, which the compiled programs
    /// don't handle yet; the fields are the purpose, such as "compile", the
    /// program, and the kind.
    #[error(
        "can't {0} a `{2}` node yet: {1} knows only Al's original node kinds, and the Fennel-form kinds (such as sym, fennel-fn, and fennel-let) are taught to it in a later change"
    )]
    NotYet(&'static str, &'static str, &'static str),
    #[error("couldn't run `fennel`: {0}")]
    Io(#[from] std::io::Error),
    /// `fennel` failed; the fields are the program it ran, such as "the
    /// seed compiler", and its stderr.
    #[error("`fennel` failed running {0}:\n{1}")]
    Fennel(&'static str, String),
}

pub type Result<T> = std::result::Result<T, Error>;

/// A compiled Al program whose value is a function of one exported tree.
pub struct Program {
    /// The program's Fennel source.
    pub source: &'static str,
    /// What the program is, for errors: "the seed compiler".
    pub name: &'static str,
    /// What `fennel` is needed for, for errors: "compile".
    pub purpose: &'static str,
}

/// Applies `program` to `tree`, a Fennel table in the shape `al export`
/// prints, and returns the string it returns, with no trailing newline.
pub fn apply(program: &Program, tree: &str) -> Result<String> {
    // Until the compiler and the show program learn the Fennel-form kinds,
    // they would turn one into a call to `unknown-node-kind`, which fails
    // only when the output is loaded. Fail here instead, with the reason.
    // A tree that doesn't parse is left for the program to report.
    if let Ok(parsed) = al_lib::import::parse(tree)
        && let Some(kind) = parsed.first_fennel_only_kind()
    {
        return Err(Error::NotYet(program.purpose, program.name, kind));
    }
    // The program starts with `;;` comment lines, so it goes on lines of
    // its own. `f` and `tree` can't capture anything: Al names all carry
    // the `al-` prefix, and the tree is data.
    let source = format!(
        "(let [f\n{}\ntree\n{tree}]\n(io.write (f tree)))\n",
        program.source
    );
    let mut child = match Command::new("fennel")
        .arg("-")
        .stdin(Stdio::piped())
        .stdout(Stdio::piped())
        .stderr(Stdio::piped())
        .spawn()
    {
        Err(err) if err.kind() == ErrorKind::NotFound => {
            return Err(Error::FennelMissing(program.purpose));
        }
        result => result?,
    };
    // Write from another thread so a large output can't fill the pipe
    // while the program is still being written.
    let mut stdin = child.stdin.take().expect("stdin is piped");
    let (written, output) = std::thread::scope(|s| {
        let writer = s.spawn(move || stdin.write_all(source.as_bytes()));
        let output = child.wait_with_output();
        (writer.join().expect("stdin writer panicked"), output)
    });
    let output = output?;
    // A fennel that exits early breaks the pipe; its stderr says why.
    if !output.status.success() {
        return Err(Error::Fennel(
            program.name,
            String::from_utf8_lossy(&output.stderr).into_owned(),
        ));
    }
    written?;
    String::from_utf8(output.stdout)
        .map_err(|err| Error::Fennel(program.name, format!("output is not UTF-8: {err}")))
}
