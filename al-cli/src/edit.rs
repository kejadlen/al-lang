//! `al import`, `al tree`, `al path`, `al parents`, and the commands that edit
//! stored trees in place, which run in the Al CLI; they stay defined here for
//! `--help` and argument errors.
//!
//! The workflow for a large program kept as an export file:
//!
//! ```sh
//! root=$(al --db x.db import program.fnl)
//! al --db x.db tree "$root" | grep 'sym compile-node'   # find an ID
//! al --db x.db set-name 42 compile-tree                  # edit it
//! al --db x.db export "$root" > program.fnl
//! ```

use clap::Subcommand;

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

/// Every command here runs in the Al CLI; see [`crate::moved_to_al`].
pub fn run(command: Command) -> color_eyre::Result<()> {
    crate::moved_to_al(match command {
        Command::Import { .. } => "import",
        Command::Tree { .. } => "tree",
        Command::Path { .. } => "path",
        Command::Parents { .. } => "parents",
        Command::SetChild { .. } => "set-child",
        Command::Replace { .. } => "replace",
        Command::InsertChild { .. } => "insert-child",
        Command::RemoveChild { .. } => "remove-child",
        Command::SetValue { .. } => "set-value",
        Command::SetName { .. } => "set-name",
        Command::SetOp { .. } => "set-op",
        Command::SetParams { .. } => "set-params",
        Command::SetNames { .. } => "set-names",
    })
}
