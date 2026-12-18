//! The compiler survives `al export` -> `al import` -> `al export`, so it can
//! be kept as an export file and edited through the store.

use al_bootstrap::compile::compile;
use al_bootstrap::compiler::compiler;
use al_lib::db::Database;

#[tokio::test]
async fn compiler_round_trips_through_import() {
    let db = Database::open_in_memory().await.unwrap();
    let built = compiler().insert(&db).await.unwrap();
    let exported = db.export(built).await.unwrap();

    let copy = Database::open_in_memory().await.unwrap();
    let imported = copy.import(&exported).await.unwrap();
    assert_eq!(copy.export(imported).await.unwrap(), exported);

    // The imported copy is the same program: it compiles to the same Fennel.
    assert_eq!(
        compile(&copy, imported).await.unwrap(),
        compile(&db, built).await.unwrap()
    );
}
