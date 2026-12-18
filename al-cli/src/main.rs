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
    /// Compile an entity to a Fennel expression
    Compile {
        /// The entity ID to compile
        #[arg(allow_negative_numbers = true)]
        entity_id: i64,
    },
    /// Show the textual representation of an entity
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
    /// Insert an if-else conditional and return the entity ID
    InsertIf {
        /// The condition entity ID
        #[arg(allow_negative_numbers = true)]
        condition: i64,
        /// The then-branch entity ID
        #[arg(allow_negative_numbers = true)]
        then_branch: i64,
        /// The else-branch entity ID
        #[arg(allow_negative_numbers = true)]
        else_branch: i64,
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
    tracing_subscriber::fmt::init();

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
            let result = db.compile(entity_id).await?;
            println!("{}", result);
        }
        Commands::Show { entity_id } => {
            let result = db.show(entity_id).await?;
            println!("{}", result);
        }
        Commands::InsertBool { value } => {
            let bool_value = value.parse::<bool>()?;
            let id = db.insert_bool(bool_value).await?;
            println!("{}", id);
        }
        Commands::InsertIf {
            condition,
            then_branch,
            else_branch,
        } => {
            let id = db.insert_if(condition, then_branch, else_branch).await?;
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
    }

    Ok(())
}
