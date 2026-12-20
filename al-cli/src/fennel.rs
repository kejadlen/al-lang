//! The insert commands for the Fennel-form node kinds, which run in the Al
//! CLI (see `crate::moved_to_al`); they stay defined here for `--help` and
//! argument errors.
//!
//! Names are Fennel symbols (`n`, `empty?`, and for `insert-sym` also
//! multi-symbols such as `table.insert`); see `al_lib::symbol`. Bodies are
//! one or more expressions, given after `--body`.

use clap::Subcommand;

// The variants are the command names, which all start with insert-.
#[allow(clippy::enum_variant_names)]
#[derive(Subcommand)]
pub enum Command {
    /// Insert nil and return the entity ID
    InsertNil,
    /// Insert a symbol and return the entity ID: n, or table.insert
    ///
    /// A symbol refers to whatever binds it: a parameter, a let, local, or
    /// var, or a Lua global such as tostring or table.insert. Fennel's
    /// special forms and macros, such as if or import-macros, are refused.
    InsertSym {
        /// The symbol, such as `acc` or `string.format`
        name: String,
    },
    /// Insert a function and return the entity ID: (fn name [params...] body...)
    ///
    /// With --name the function can call itself by that name, and Fennel
    /// also binds the name where the function is defined.
    InsertFn {
        /// The function's own name, for recursion
        #[arg(long)]
        name: Option<String>,
        /// Parameter names, in order
        params: Vec<String>,
        /// The body expressions' entity IDs, in order
        #[arg(long, required = true, num_args = 1.., allow_negative_numbers = true)]
        body: Vec<i64>,
    },
    /// Insert a let and return the entity ID: (let [name value ...] body...)
    ///
    /// Bindings are made in order, so each value sees the names before it,
    /// and the body sees them all.
    InsertLet {
        /// Bindings as NAME=ENTITY-ID, such as `x=7`
        #[arg(required = true, value_name = "NAME=ID", value_parser = crate::parse_binding)]
        bindings: Vec<(String, i64)>,
        /// The body expressions' entity IDs, in order
        #[arg(long, required = true, num_args = 1.., allow_negative_numbers = true)]
        body: Vec<i64>,
    },
    /// Insert a do and return the entity ID: (do body...)
    InsertDo {
        /// The body expressions' entity IDs, in order
        #[arg(required = true, allow_negative_numbers = true)]
        body: Vec<i64>,
    },
    /// Insert a local and return the entity ID: (local name value)
    InsertLocal {
        name: String,
        #[arg(allow_negative_numbers = true)]
        value: i64,
    },
    /// Insert a var and return the entity ID: (var name value)
    InsertVar {
        name: String,
        #[arg(allow_negative_numbers = true)]
        value: i64,
    },
    /// Insert a set and return the entity ID: (set target value)
    InsertSet {
        /// A sym (a var, or a field as in t.x) or a `.` node to assign to
        #[arg(allow_negative_numbers = true)]
        target: i64,
        #[arg(allow_negative_numbers = true)]
        value: i64,
    },
    /// Insert an each loop and return the entity ID: (each [names... iterator] body...)
    ///
    /// For example, names `i v` and an iterator that is a call to
    /// `ipairs`.
    InsertEach {
        /// The names each step binds, such as `i v`
        #[arg(required = true)]
        names: Vec<String>,
        /// The iterator expression's entity ID, such as (ipairs xs)
        #[arg(long, allow_negative_numbers = true)]
        iterator: i64,
        /// The body expressions' entity IDs, in order
        #[arg(long, required = true, num_args = 1.., allow_negative_numbers = true)]
        body: Vec<i64>,
    },
    /// Insert a numeric for loop and return the entity ID: (for [name start stop step] body...)
    ///
    /// The step is required; use a literal 1 to count by one.
    InsertFor {
        name: String,
        #[arg(allow_negative_numbers = true)]
        start: i64,
        #[arg(allow_negative_numbers = true)]
        stop: i64,
        #[arg(allow_negative_numbers = true)]
        step: i64,
        /// The body expressions' entity IDs, in order
        #[arg(long, required = true, num_args = 1.., allow_negative_numbers = true)]
        body: Vec<i64>,
    },
    /// Insert a key-value table and return the entity ID: {:key value ...}
    InsertTable {
        /// Entries as KEY=ENTITY-ID, such as `kind=4`; the key is any
        /// string, split from the ID at the last `=`
        #[arg(value_name = "KEY=ID", value_parser = parse_entry)]
        entries: Vec<(String, i64)>,
    },
    /// Insert a table read and return the entity ID: (. table key...)
    InsertDot {
        /// The table's entity ID
        #[arg(allow_negative_numbers = true)]
        table: i64,
        /// The keys' entity IDs, each read from the value before it
        #[arg(required = true, allow_negative_numbers = true)]
        keys: Vec<i64>,
    },
    /// Insert an operator and return the entity ID: (op operands...)
    InsertOp {
        /// One of + - * / // % .. = not= < > <= >= and or not length
        #[arg(allow_hyphen_values = true)]
        op: String,
        /// Operand entity IDs
        #[arg(allow_negative_numbers = true)]
        operands: Vec<i64>,
    },
}

fn parse_entry(s: &str) -> Result<(String, i64), String> {
    let (key, id) = s
        .rsplit_once('=')
        .ok_or_else(|| format!("expected KEY=ID, such as kind=4, got {s:?}"))?;
    let id = id
        .parse()
        .map_err(|_| format!("expected an entity ID after the last `=` in {s:?}"))?;
    Ok((key.to_string(), id))
}

/// Every command here runs in the Al CLI; see [`crate::moved_to_al`].
pub fn run(command: Command) -> color_eyre::Result<()> {
    crate::moved_to_al(match command {
        Command::InsertNil => "insert-nil",
        Command::InsertSym { .. } => "insert-sym",
        Command::InsertFn { .. } => "insert-fn",
        Command::InsertLet { .. } => "insert-let",
        Command::InsertDo { .. } => "insert-do",
        Command::InsertLocal { .. } => "insert-local",
        Command::InsertVar { .. } => "insert-var",
        Command::InsertSet { .. } => "insert-set",
        Command::InsertEach { .. } => "insert-each",
        Command::InsertFor { .. } => "insert-for",
        Command::InsertTable { .. } => "insert-table",
        Command::InsertDot { .. } => "insert-dot",
        Command::InsertOp { .. } => "insert-op",
    })
}
