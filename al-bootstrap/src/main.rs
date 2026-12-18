//! `build-compiler DB-PATH`: insert the compiler program into a database and
//! print its root entity ID, like an `al insert-*` command.

use std::process::ExitCode;

use al_bootstrap::compiler::compiler;
use al_lib::db::Database;

#[tokio::main]
async fn main() -> ExitCode {
    let args: Vec<String> = std::env::args().skip(1).collect();
    let [db_path] = args.as_slice() else {
        eprintln!("usage: build-compiler DB-PATH");
        return ExitCode::from(2);
    };
    let result = async {
        let db = Database::open(&format!("sqlite:{db_path}?mode=rwc")).await?;
        compiler().insert(&db).await
    }
    .await;
    match result {
        Ok(id) => {
            println!("{id}");
            ExitCode::SUCCESS
        }
        Err(err) => {
            eprintln!("build-compiler: {err}");
            ExitCode::FAILURE
        }
    }
}
