mod edit;
mod fennel;

use clap::error::{ContextKind, ContextValue, ErrorKind};
use clap::{Parser, Subcommand};

#[derive(Parser)]
#[command(name = "al")]
#[command(about = "AL language CLI", long_about = None)]
struct Cli {
    /// Database file path
    #[arg(long)]
    db: String,

    #[command(subcommand)]
    command: Commands,
}

#[derive(Subcommand)]
enum Commands {
    /// Insert a literal value and return the entity ID
    InsertLiteral {
        /// The integer value
        #[arg(allow_negative_numbers = true)]
        value: i64,
    },
    /// Print an entity's subtree as a Fennel table literal
    Export {
        /// The entity ID to export
        #[arg(allow_negative_numbers = true)]
        entity_id: i64,
    },
    /// Compile an entity to a Fennel expression (runs the seed compiler under `fennel`)
    Compile {
        /// The entity ID to compile
        #[arg(allow_negative_numbers = true)]
        entity_id: i64,
    },
    /// Show the textual representation of an entity (runs the show program under `fennel`)
    Show {
        /// The entity ID to show
        #[arg(allow_negative_numbers = true)]
        entity_id: i64,
    },
    /// Insert a boolean value and return the entity ID
    InsertBool {
        /// The boolean value (true or false)
        value: String,
    },
    /// Insert an if and return the entity ID: (if c1 t1 [c2 t2]... [else])
    ///
    /// Conditions and branches come in pairs, and a last, unpaired child is
    /// the else: `insert-if C T E` is (if C T E). Without an else, the
    /// value is nil when no condition holds.
    InsertIf {
        /// Condition and branch entity IDs, then an optional else
        #[arg(required = true, num_args = 2.., value_name = "ID", allow_negative_numbers = true)]
        children: Vec<i64>,
    },
    /// Insert a function call and return the entity ID: (callee args...)
    InsertCall {
        /// The entity ID of the function to call (any expression)
        #[arg(allow_negative_numbers = true)]
        callee: i64,
        /// Argument entity IDs, in order
        #[arg(allow_negative_numbers = true)]
        args: Vec<i64>,
    },
    /// Insert a string literal and return the entity ID
    ///
    /// Quotes, backslashes, and newlines are stored as given; use shell
    /// quoting such as $'a\nb' for control characters.
    InsertString {
        /// The text
        #[arg(allow_hyphen_values = true)]
        value: String,
    },
    /// Insert a sequence table and return the entity ID: [elements...]
    InsertList {
        /// Element entity IDs, in order (none makes an empty list)
        #[arg(allow_negative_numbers = true)]
        elements: Vec<i64>,
    },
    /// Insert a length and return the entity ID: (length list)
    ///
    /// Read an element with insert-dot: (. list index), 1-based.
    InsertLength {
        /// The entity ID of the list or string
        #[arg(allow_negative_numbers = true)]
        list: i64,
    },
    #[command(flatten)]
    Edit(edit::Command),
    #[command(flatten)]
    Fennel(fennel::Command),
}

/// What to use instead of an insert command that went with Al's old node
/// kinds, or `None` for any other name.
///
/// They are checked when clap finds no such subcommand, rather than kept
/// as hidden subcommands, so a removed name costs nothing in the command
/// list, and a later command that reuses one (the Fennel `insert-let`)
/// simply takes precedence; its entry here is then dead and can go.
fn removed_command(name: &str) -> Option<&'static str> {
    Some(match name {
        "insert-operation" => {
            "use insert-op, which takes Fennel's operators: = and not= for == and !=, and // for Al's flooring /"
        }
        "insert-function" => {
            "use insert-fennel-fn, with --name to recurse and --body before the body IDs"
        }
        "insert-variable" => "a reference is now a symbol, so use insert-sym",
        "insert-let" => {
            "use insert-fennel-let, whose bindings are sequential as in Fennel (Al's let was recursive), with --body before the body IDs"
        }
        "insert-string-operation" => {
            "use insert-op .. for .., a call to tostring (insert-sym tostring, then insert-call) for int->string, and for string->fennel, which Fennel lacks, a function that quotes with string.gsub as the compiler's string->fennel does"
        }
        "insert-index" => "use insert-dot LIST INDEX",
        "insert-concat" => {
            "Fennel has no ++, so build the new list with insert-each and a call to table.insert"
        }
        "insert-field" => "use insert-dot TABLE KEY, with KEY an insert-string of the field's name",
        _ => return None,
    })
}

/// Parses the command line, explaining a removed insert command by what
/// replaces it, and exiting on any error as clap does.
fn parse_cli() -> Cli {
    let err = match Cli::try_parse() {
        Ok(cli) => return cli,
        Err(err) => err,
    };
    if err.kind() == ErrorKind::InvalidSubcommand
        && let Some(ContextValue::String(name)) = err.get(ContextKind::InvalidSubcommand)
        && let Some(instead) = removed_command(name)
    {
        eprintln!("error: `{name}` is gone, along with Al's old node kinds: {instead}");
        std::process::exit(2);
    }
    err.exit()
}

fn parse_binding(s: &str) -> Result<(String, i64), String> {
    let (name, id) = s
        .split_once('=')
        .ok_or_else(|| format!("expected NAME=ID, such as fact=7, got {s:?}"))?;
    let id = id
        .parse()
        .map_err(|_| format!("expected an entity ID after `=` in {s:?}"))?;
    Ok((name.to_string(), id))
}

#[tokio::main]
async fn main() -> color_eyre::Result<()> {
    color_eyre::install()?;
    // Logs go to stderr, so that stdout holds only what a command prints,
    // such as the new entity ID that scripts read.
    tracing_subscriber::fmt()
        .with_writer(std::io::stderr)
        .init();

    let cli = parse_cli();

    let db_url = format!("sqlite:{}?mode=rwc", cli.db);
    let db = al_lib::db::Database::open(&db_url).await?;

    match cli.command {
        Commands::InsertLiteral { value } => {
            let id = db.insert_literal(value).await?;
            println!("{}", id);
        }
        Commands::Export { entity_id } => {
            let result = db.export(entity_id).await?;
            println!("{}", result);
        }
        Commands::Compile { entity_id } => {
            let result = al_bootstrap::compile::compile(&db, entity_id).await?;
            println!("{}", result);
        }
        Commands::Show { entity_id } => {
            let result = al_bootstrap::show::show(&db, entity_id).await?;
            println!("{}", result);
        }
        Commands::InsertBool { value } => {
            let bool_value = value.parse::<bool>()?;
            let id = db.insert_bool(bool_value).await?;
            println!("{}", id);
        }
        Commands::InsertIf { children } => {
            let id = db.insert_if_branches(&children).await?;
            println!("{}", id);
        }
        Commands::InsertCall { callee, args } => {
            let id = db.insert_call(callee, &args).await?;
            println!("{}", id);
        }
        Commands::InsertString { value } => {
            let id = db.insert_string(&value).await?;
            println!("{}", id);
        }
        Commands::InsertList { elements } => {
            let id = db.insert_list(&elements).await?;
            println!("{}", id);
        }
        Commands::InsertLength { list } => {
            let id = db.insert_length(list).await?;
            println!("{}", id);
        }
        Commands::Edit(command) => edit::run(&db, command).await?,
        Commands::Fennel(command) => fennel::run(&db, command).await?,
    }

    Ok(())
}
