mod edit;
mod fennel;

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
    /// Insert an operation and return the entity ID
    InsertOperation {
        /// The operator (+, -, *, /, ==, !=, <, >, <=, >=)
        operator: String,
        /// Child entity IDs
        #[arg(allow_negative_numbers = true)]
        child_ids: Vec<i64>,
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
    /// Insert a function and return the entity ID: (fn [params...] body)
    InsertFunction {
        /// Parameter names, in order (lowercase kebab-case, such as `n` or `acc-list`)
        params: Vec<String>,
        /// The body entity ID, in which the parameters are in scope
        #[arg(long, allow_negative_numbers = true)]
        body: i64,
    },
    /// Insert a reference to a variable bound by an enclosing function or let
    InsertVariable {
        /// The variable name (lowercase kebab-case)
        name: String,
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
    /// Insert a recursive let and return the entity ID: (let [name value ...] body)
    ///
    /// Every name is in scope in every value and in the body, so functions
    /// bound by one let can call themselves and each other.
    InsertLet {
        /// Bindings as NAME=ENTITY-ID, such as `fact=7`; values are evaluated in order
        #[arg(required = true, value_name = "NAME=ID", value_parser = parse_binding)]
        bindings: Vec<(String, i64)>,
        /// The body entity ID
        #[arg(long, allow_negative_numbers = true)]
        body: i64,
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
    /// Insert a string operation and return the entity ID
    InsertStringOperation {
        /// `..` (2 operands), `int->string` (1), or `string->fennel` (1: the
        /// string as Fennel source, quotes included)
        operator: String,
        /// Operand entity IDs
        #[arg(allow_negative_numbers = true)]
        child_ids: Vec<i64>,
    },
    /// Insert a list and return the entity ID: [elements...]
    InsertList {
        /// Element entity IDs, in order (none makes an empty list)
        #[arg(allow_negative_numbers = true)]
        elements: Vec<i64>,
    },
    /// Insert a list element read and return the entity ID: (. list index)
    ///
    /// Indexes start at 1; an index outside the list gives nil.
    InsertIndex {
        /// The entity ID of the list
        #[arg(allow_negative_numbers = true)]
        list: i64,
        /// The entity ID of the 1-based index
        #[arg(allow_negative_numbers = true)]
        index: i64,
    },
    /// Insert a list length and return the entity ID: (# list)
    InsertLength {
        /// The entity ID of the list
        #[arg(allow_negative_numbers = true)]
        list: i64,
    },
    /// Insert a list concatenation and return the entity ID: (++ left right)
    ///
    /// The result is a new list; to append one element, concat a
    /// one-element list.
    InsertConcat {
        /// The entity ID of the first list
        #[arg(allow_negative_numbers = true)]
        left: i64,
        /// The entity ID of the list to add after it
        #[arg(allow_negative_numbers = true)]
        right: i64,
    },
    /// Insert a table field read and return the entity ID: (. table :name)
    ///
    /// Reads the value under a string key, such as `kind` in a tree loaded
    /// from `al export` output.
    InsertField {
        /// The entity ID of the table
        #[arg(allow_negative_numbers = true)]
        table: i64,
        /// The field name (lowercase kebab-case, such as `kind` or `children`)
        name: String,
    },
    #[command(flatten)]
    Edit(edit::Command),
    #[command(flatten)]
    Fennel(fennel::Command),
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
    let db = al_lib::db::Database::open(&db_url).await?;

    match cli.command {
        Commands::InsertLiteral { value } => {
            let id = db.insert_literal(value).await?;
            println!("{}", id);
        }
        Commands::InsertOperation {
            operator,
            child_ids,
        } => {
            let id = db.insert_operation(&operator, &child_ids).await?;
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
        Commands::InsertFunction { params, body } => {
            let params: Vec<&str> = params.iter().map(String::as_str).collect();
            let id = db.insert_function(&params, body).await?;
            println!("{}", id);
        }
        Commands::InsertVariable { name } => {
            let id = db.insert_variable(&name).await?;
            println!("{}", id);
        }
        Commands::InsertCall { callee, args } => {
            let id = db.insert_call(callee, &args).await?;
            println!("{}", id);
        }
        Commands::InsertLet { bindings, body } => {
            let bindings: Vec<(&str, i64)> = bindings
                .iter()
                .map(|(name, value)| (name.as_str(), *value))
                .collect();
            let id = db.insert_let(&bindings, body).await?;
            println!("{}", id);
        }
        Commands::InsertString { value } => {
            let id = db.insert_string(&value).await?;
            println!("{}", id);
        }
        Commands::InsertStringOperation {
            operator,
            child_ids,
        } => {
            let id = db.insert_string_operation(&operator, &child_ids).await?;
            println!("{}", id);
        }
        Commands::InsertList { elements } => {
            let id = db.insert_list(&elements).await?;
            println!("{}", id);
        }
        Commands::InsertIndex { list, index } => {
            let id = db.insert_index(list, index).await?;
            println!("{}", id);
        }
        Commands::InsertLength { list } => {
            let id = db.insert_length(list).await?;
            println!("{}", id);
        }
        Commands::InsertConcat { left, right } => {
            let id = db.insert_concat(left, right).await?;
            println!("{}", id);
        }
        Commands::InsertField { table, name } => {
            let id = db.insert_field(table, &name).await?;
            println!("{}", id);
        }
        Commands::Edit(command) => edit::run(&db, command).await?,
        Commands::Fennel(command) => fennel::run(&db, command).await?,
    }

    Ok(())
}
