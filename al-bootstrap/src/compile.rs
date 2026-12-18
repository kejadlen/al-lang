//! `al compile`: compile a subtree to Fennel by running the seed.
//!
//! The seed (`seed.fnl`, embedded here with `include_str!`) is the Al
//! compiler compiled by itself. [`compile`] exports the subtree and hands
//! `fennel` one program on stdin that loads the seed and applies it to the
//! exported tree, so it needs no files on disk and works from any
//! directory. It does what `driver.fnl` does with a compiler and a tree file.
//!
//! The Fennel this produces is described in `compiler.rs`: names get an `al-`
//! prefix, `/` becomes `//`, a let declares every name with `var` before
//! setting any, and an unknown node kind compiles to a call to
//! `unknown-node-kind`, which fails when loaded.

use std::io::{ErrorKind, Write};
use std::process::{Command, Stdio};

use al_lib::db::Database;

/// The checked-in seed compiler.
pub const SEED: &str = include_str!("../seed.fnl");

#[derive(Debug, thiserror::Error)]
pub enum Error {
    #[error(transparent)]
    Db(#[from] al_lib::db::Error),
    #[error(
        "`fennel` is required to compile, and it isn't on PATH. Install Fennel (https://fennel-lang.org), or run in the dev shell (`nix develop`)."
    )]
    FennelMissing,
    #[error("couldn't run `fennel`: {0}")]
    Io(#[from] std::io::Error),
    #[error("`fennel` failed running the seed compiler:\n{0}")]
    Fennel(String),
}

pub type Result<T> = std::result::Result<T, Error>;

/// Returns a Fennel expression for the subtree rooted at `entity_id`.
pub async fn compile(db: &Database, entity_id: i64) -> Result<String> {
    compile_tree(&db.export(entity_id).await?)
}

/// Compiles `tree`, a Fennel table in the shape `al export` prints, with the
/// seed. The result has no trailing newline.
pub fn compile_tree(tree: &str) -> Result<String> {
    // The seed starts with `;;` comment lines, so it goes on lines of its
    // own. `compile` and `tree` can't capture anything: the seed's names
    // all carry the `al-` prefix, and the tree is data.
    let program = format!("(let [compile\n{SEED}\ntree\n{tree}]\n(io.write (compile tree)))\n");
    let mut child = match Command::new("fennel")
        .arg("-")
        .stdin(Stdio::piped())
        .stdout(Stdio::piped())
        .stderr(Stdio::piped())
        .spawn()
    {
        Err(err) if err.kind() == ErrorKind::NotFound => return Err(Error::FennelMissing),
        result => result?,
    };
    // Write from another thread so a large output can't fill the pipe
    // while the program is still being written.
    let mut stdin = child.stdin.take().expect("stdin is piped");
    let (written, output) = std::thread::scope(|s| {
        let writer = s.spawn(move || stdin.write_all(program.as_bytes()));
        let output = child.wait_with_output();
        (writer.join().expect("stdin writer panicked"), output)
    });
    let output = output?;
    // A fennel that exits early breaks the pipe; its stderr says why.
    if !output.status.success() {
        return Err(Error::Fennel(
            String::from_utf8_lossy(&output.stderr).into_owned(),
        ));
    }
    written?;
    String::from_utf8(output.stdout)
        .map_err(|err| Error::Fennel(format!("output is not UTF-8: {err}")))
}
