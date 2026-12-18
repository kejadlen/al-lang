//! The insert commands for the Fennel-form node kinds. See `al_lib::node`.
//!
//! Names are Fennel symbols (`n`, `empty?`, and for `insert-sym` also
//! multi-symbols such as `table.insert`); see `al_lib::symbol`. Bodies are
//! one or more expressions, given after `--body`.

use al_lib::db::Database;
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
    /// Insert a Fennel function and return the entity ID: (fn name [params...] body...)
    ///
    /// With --name the function can call itself by that name, and Fennel
    /// also binds the name where the function is defined.
    InsertFennelFn {
        /// The function's own name, for recursion
        #[arg(long)]
        name: Option<String>,
        /// Parameter names, in order
        params: Vec<String>,
        /// The body expressions' entity IDs, in order
        #[arg(long, required = true, num_args = 1.., allow_negative_numbers = true)]
        body: Vec<i64>,
    },
    /// Insert a Fennel let and return the entity ID: (let [name value ...] body...)
    ///
    /// Bindings are made in order, so each value sees the names before it,
    /// and the body sees them all.
    InsertFennelLet {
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
    /// Insert a Fennel var, a local that set can change: (var name value)
    InsertFennelVar {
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
    /// Insert a Fennel operator and return the entity ID: (op operands...)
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

fn strs(v: &[String]) -> Vec<&str> {
    v.iter().map(String::as_str).collect()
}

fn pairs(v: &[(String, i64)]) -> Vec<(&str, i64)> {
    v.iter().map(|(s, id)| (s.as_str(), *id)).collect()
}

pub async fn run(db: &Database, command: Command) -> color_eyre::Result<()> {
    let id = match command {
        Command::InsertNil => db.insert_nil().await?,
        Command::InsertSym { name } => db.insert_sym(&name).await?,
        Command::InsertFennelFn { name, params, body } => {
            db.insert_fennel_fn(name.as_deref(), &strs(&params), &body)
                .await?
        }
        Command::InsertFennelLet { bindings, body } => {
            db.insert_fennel_let(&pairs(&bindings), &body).await?
        }
        Command::InsertDo { body } => db.insert_do(&body).await?,
        Command::InsertLocal { name, value } => db.insert_local(&name, value).await?,
        Command::InsertFennelVar { name, value } => db.insert_fennel_var(&name, value).await?,
        Command::InsertSet { target, value } => db.insert_set(target, value).await?,
        Command::InsertEach {
            names,
            iterator,
            body,
        } => db.insert_each(&strs(&names), iterator, &body).await?,
        Command::InsertFor {
            name,
            start,
            stop,
            step,
            body,
        } => db.insert_for(&name, start, stop, step, &body).await?,
        Command::InsertTable { entries } => db.insert_table(&pairs(&entries)).await?,
        Command::InsertDot { table, keys } => db.insert_dot(table, &keys).await?,
        Command::InsertOp { op, operands } => db.insert_fennel_op(&op, &operands).await?,
    };
    println!("{id}");
    Ok(())
}
