//! `al import`, `al tree`, `al parents`, and the commands that edit stored
//! trees in place. See `al_lib::edit` for what each edit allows.
//!
//! The workflow for a large program kept as an export file:
//!
//! ```sh
//! root=$(al --db x.db import program.fnl)
//! al --db x.db tree "$root" | grep 'sym compile-node'   # find an ID
//! al --db x.db set-name 42 compile-tree                  # edit it
//! al --db x.db export "$root" > program.fnl
//! ```

use std::io::Read;

use al_lib::db::Database;
use clap::Subcommand;
use color_eyre::eyre::WrapErr;

#[derive(Subcommand)]
pub enum Command {
    /// Insert a tree from an `al export` file and print the root's entity ID
    ///
    /// The checker (runs under `fennel`) checks the whole tree first, so a
    /// bad file inserts nothing, and the error names the path to the node.
    Import {
        /// The file to read, or `-` for stdin
        file: String,
    },
    /// Print a subtree one node per line, each with its entity ID
    ///
    /// Each line is the ID, then the node indented by depth after its
    /// 1-based position in its parent (let values also show the name they
    /// bind): `10   1 fact: fn fact [n]`. Use it with grep to find the IDs that
    /// the edit commands take.
    Tree {
        /// The root entity ID
        #[arg(allow_negative_numbers = true)]
        entity_id: i64,
        /// Leave out nodes more than this many levels below the root
        #[arg(long)]
        depth: Option<usize>,
    },
    /// Print the chain of ancestors from the root down to an entity
    ///
    /// Lines are like `tree`'s, one level deeper each: the ID, then the
    /// position in the line above, then the node. So a line's position and
    /// the ID above it are the PARENT and POSITION that `set-child` takes.
    /// A node with several parents prints one chain for each, headed
    /// `path N of M`.
    Path {
        #[arg(allow_negative_numbers = true)]
        entity_id: i64,
    },
    /// Print each place an entity is a child, as PARENT-ID POSITION
    Parents {
        #[arg(allow_negative_numbers = true)]
        entity_id: i64,
    },
    /// Make CHILD the child of PARENT at POSITION (1-based), in place of the child there
    SetChild {
        #[arg(allow_negative_numbers = true)]
        parent: i64,
        position: usize,
        #[arg(allow_negative_numbers = true)]
        child: i64,
    },
    /// Put NEW everywhere OLD is a child
    ///
    /// To change a node's kind or rewrite a subtree, build the new one with
    /// insert-* or import, then replace the old one with it.
    Replace {
        #[arg(allow_negative_numbers = true)]
        old: i64,
        #[arg(allow_negative_numbers = true)]
        new: i64,
    },
    /// Insert CHILD at POSITION where a kind's child count varies
    ///
    /// Later children move one position on. This works on lists, call
    /// arguments (from position 2, after the callee), if children, bodies,
    /// `.` keys, operands, and with --name on let bindings and table
    /// entries. A new binding goes at 1 (before the first) to the number of
    /// bindings + 1 (just before the body); a let takes a body
    /// expression without --name.
    InsertChild {
        #[arg(allow_negative_numbers = true)]
        parent: i64,
        position: usize,
        #[arg(allow_negative_numbers = true)]
        child: i64,
        /// The name a let binds to CHILD, or the key a table gives it
        #[arg(long)]
        name: Option<String>,
    },
    /// Remove the child at POSITION where a kind's child count varies
    RemoveChild {
        #[arg(allow_negative_numbers = true)]
        parent: i64,
        position: usize,
    },
    /// Set the value of an int, bool, or str node
    SetValue {
        #[arg(allow_negative_numbers = true)]
        entity_id: i64,
        /// An integer, true or false, or the string's text
        #[arg(allow_hyphen_values = true)]
        value: String,
    },
    /// Set the name of a sym, local, var, for, or fn node
    SetName {
        #[arg(allow_negative_numbers = true)]
        entity_id: i64,
        /// The new name; leave it out to make a fn anonymous
        name: Option<String>,
    },
    /// Set the operator of a Fennel operator node, such as + or not=
    SetOp {
        #[arg(allow_negative_numbers = true)]
        entity_id: i64,
        #[arg(allow_hyphen_values = true)]
        op: String,
    },
    /// Set the parameters of a fn node
    SetParams {
        #[arg(allow_negative_numbers = true)]
        entity_id: i64,
        /// The new parameters, in order (none for a function of no arguments)
        params: Vec<String>,
    },
    /// Rename a let's bindings or a table's keys, one per child in order, or set an each's names
    SetNames {
        #[arg(allow_negative_numbers = true)]
        entity_id: i64,
        #[arg(required = true)]
        names: Vec<String>,
    },
}

fn strs(v: &[String]) -> Vec<&str> {
    v.iter().map(String::as_str).collect()
}

/// Reads `src`, checks it with the checker, and inserts it, returning the
/// root's ID. The store is unchanged when reading or checking fails.
async fn import(db: &Database, src: &str) -> color_eyre::Result<i64> {
    let data = al_lib::import::read(src)?;
    al_bootstrap::check::check(&data)?;
    Ok(db.insert(&data).await?)
}

pub async fn run(db: &Database, command: Command) -> color_eyre::Result<()> {
    match command {
        Command::Import { file } => {
            let src = if file == "-" {
                let mut src = String::new();
                std::io::stdin()
                    .read_to_string(&mut src)
                    .wrap_err("couldn't read stdin")?;
                src
            } else {
                std::fs::read_to_string(&file).wrap_err_with(|| format!("couldn't read {file}"))?
            };
            let id = import(db, &src)
                .await
                .wrap_err_with(|| format!("couldn't import {file}"))?;
            println!("{id}");
        }
        Command::Tree { entity_id, depth } => {
            println!(
                "{}",
                al_bootstrap::outline::outline(db, entity_id, depth).await?
            )
        }
        Command::Path { entity_id } => {
            println!("{}", al_bootstrap::outline::path(db, entity_id).await?)
        }
        Command::Parents { entity_id } => {
            for (parent, position) in db.parents(entity_id).await? {
                println!("{parent} {position}");
            }
        }
        Command::SetChild {
            parent,
            position,
            child,
        } => db.set_child(parent, position, child).await?,
        Command::Replace { old, new } => {
            db.replace(old, new).await?;
        }
        Command::InsertChild {
            parent,
            position,
            child,
            name,
        } => {
            db.insert_child(parent, position, child, name.as_deref())
                .await?
        }
        Command::RemoveChild { parent, position } => db.remove_child(parent, position).await?,
        Command::SetValue { entity_id, value } => db.set_value(entity_id, &value).await?,
        Command::SetName { entity_id, name } => match name {
            Some(name) => db.set_name(entity_id, &name).await?,
            None => db.clear_name(entity_id).await?,
        },
        Command::SetOp { entity_id, op } => db.set_op(entity_id, &op).await?,
        Command::SetParams { entity_id, params } => {
            db.set_params(entity_id, &strs(&params)).await?
        }
        Command::SetNames { entity_id, names } => db.set_names(entity_id, &strs(&names)).await?,
    }
    Ok(())
}
