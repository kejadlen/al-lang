use sqlx::SqlitePool;

#[derive(Debug, thiserror::Error)]
pub enum Error {
    #[error(transparent)]
    Sqlx(#[from] sqlx::Error),
}

pub type Result<T> = std::result::Result<T, Error>;

pub struct Database {
    pub(crate) pool: SqlitePool,
}

impl Database {
    pub async fn open(url: &str) -> Result<Self> {
        let pool = SqlitePool::connect(url).await?;
        let db = Self { pool };
        db.create_schema().await?;
        Ok(db)
    }

    pub async fn open_in_memory() -> Result<Self> {
        let pool = SqlitePool::connect("sqlite::memory:").await?;
        let db = Self { pool };
        db.create_schema().await?;
        Ok(db)
    }

    async fn create_schema(&self) -> Result<()> {
        sqlx::raw_sql(
            "PRAGMA foreign_keys = ON;

            CREATE TABLE IF NOT EXISTS entities (
                id INTEGER PRIMARY KEY AUTOINCREMENT
            );

            CREATE TABLE IF NOT EXISTS literals (
                entity_id INTEGER PRIMARY KEY REFERENCES entities(id),
                value INTEGER NOT NULL
            );

            CREATE TABLE IF NOT EXISTS operations (
                entity_id INTEGER PRIMARY KEY REFERENCES entities(id),
                operator TEXT NOT NULL CHECK(operator IN ('+', '-', '*', '/'))
            );

            CREATE TABLE IF NOT EXISTS children (
                parent_id INTEGER NOT NULL REFERENCES entities(id),
                child_id INTEGER NOT NULL REFERENCES entities(id),
                position INTEGER NOT NULL,
                UNIQUE(parent_id, position)
            );",
        )
        .execute(&self.pool)
        .await?;
        Ok(())
    }

    pub async fn insert_literal(&self, value: i64) -> Result<i64> {
        let mut tx = self.pool.begin().await?;

        sqlx::query("INSERT INTO entities DEFAULT VALUES")
            .execute(&mut *tx)
            .await?;

        let entity_id: i64 = sqlx::query_scalar("SELECT last_insert_rowid()")
            .fetch_one(&mut *tx)
            .await?;

        sqlx::query("INSERT INTO literals (entity_id, value) VALUES (?, ?)")
            .bind(entity_id)
            .bind(value)
            .execute(&mut *tx)
            .await?;

        tx.commit().await?;

        Ok(entity_id)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[tokio::test]
    async fn creates_schema() -> Result<()> {
        let db = Database::open_in_memory().await?;

        let tables: Vec<String> = sqlx::query_scalar(
            "SELECT name FROM sqlite_master WHERE type='table' AND name != 'sqlite_sequence' ORDER BY name",
        )
        .fetch_all(&db.pool)
        .await?;

        assert_eq!(
            tables,
            vec!["children", "entities", "literals", "operations"]
        );
        Ok(())
    }

    #[tokio::test]
    async fn insert_literal_returns_entity_id() -> Result<()> {
        let db = Database::open_in_memory().await?;
        let id = db.insert_literal(42).await?;
        assert_eq!(id, 1);

        let id2 = db.insert_literal(99).await?;
        assert_eq!(id2, 2);
        Ok(())
    }

    #[tokio::test]
    async fn insert_literal_stores_value() -> Result<()> {
        let db = Database::open_in_memory().await?;
        let id = db.insert_literal(42).await?;

        let value: i64 = sqlx::query_scalar("SELECT value FROM literals WHERE entity_id = ?")
            .bind(id)
            .fetch_one(&db.pool)
            .await?;

        assert_eq!(value, 42);
        Ok(())
    }
}
