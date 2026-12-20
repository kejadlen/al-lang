mod edit;
mod fennel;

use clap::{Parser, Subcommand};
use color_eyre::eyre::WrapErr;

#[derive(Parser)]
#[command(name = "al", bin_name = "al")]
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
    /// Print an entity's subtree as an export file, a Fennel table literal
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

/// The error for a command the Al CLI runs: `bin/al` handles it, and
/// hands `al-rust` only what it doesn't handle, so this runs only when
/// `al-rust` is run directly. The command stays defined here for `--help`
/// and for argument errors, which `bin/al` leaves to this binary.
pub(crate) fn moved_to_al(command: &str) -> color_eyre::Result<()> {
    Err(color_eyre::eyre::eyre!(
        "`{command}` runs in the Al CLI; run it with bin/al"
    ))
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

    let cli = Cli::parse();

    let db_url = format!("sqlite:{}?mode=rwc", cli.db);
    let db = al_lib::db::Database::open(&db_url)
        .await
        .wrap_err_with(|| format!("couldn't open {}", cli.db))?;

    match cli.command {
        Commands::InsertLiteral { value } => {
            let id = db.insert_literal(value).await?;
            println!("{}", id);
        }
        Commands::Export { .. } => moved_to_al("export")?,
        Commands::Compile { .. } => moved_to_al("compile")?,
        Commands::Show { .. } => moved_to_al("show")?,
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
