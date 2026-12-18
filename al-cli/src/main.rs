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
    /// Evaluate an entity and return the integer result
    Eval {
        /// The entity ID to evaluate
        #[arg(allow_negative_numbers = true)]
        entity_id: i64,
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
        Commands::Eval { entity_id } => {
            let result = db.eval(entity_id).await?;
            println!("{}", result);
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
    }

    Ok(())
}
