//! `build-program PROGRAM DB-PATH`: insert an Al program (`compiler` or
//! `show`) into a database and print its root entity ID, like an
//! `al insert-*` command.

use std::process::ExitCode;

use al_bootstrap::compiler::compiler;
use al_bootstrap::printer::printer;
use al_lib::db::Database;

const USAGE: &str = "usage: build-program compiler|show DB-PATH";

#[tokio::main]
async fn main() -> ExitCode {
    let args: Vec<String> = std::env::args().skip(1).collect();
    let [program, db_path] = args.as_slice() else {
        eprintln!("{USAGE}");
        return ExitCode::from(2);
    };
    let program = match program.as_str() {
        "compiler" => compiler(),
        "show" => printer(),
        _ => {
            eprintln!("build-program: unknown program {program:?}\n{USAGE}");
            return ExitCode::from(2);
        }
    };
    let result = async {
        let db = Database::open(&format!("sqlite:{db_path}?mode=rwc")).await?;
        program.insert(&db).await
    }
    .await;
    match result {
        Ok(id) => {
            println!("{id}");
            ExitCode::SUCCESS
        }
        Err(err) => {
            eprintln!("build-program: {err}");
            ExitCode::FAILURE
        }
    }
}
