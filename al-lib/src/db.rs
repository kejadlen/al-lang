use color_eyre::Result;
use rusqlite::Connection;

pub struct Database {
    pub(crate) conn: Connection,
}

impl Database {
    pub fn open(path: &str) -> Result<Self> {
        let conn = Connection::open(path)?;
        let db = Self { conn };
        db.create_schema()?;
        Ok(db)
    }

    pub fn open_in_memory() -> Result<Self> {
        let conn = Connection::open_in_memory()?;
        let db = Self { conn };
        db.create_schema()?;
        Ok(db)
    }

    fn create_schema(&self) -> Result<()> {
        self.conn.execute_batch(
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
        )?;
        Ok(())
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn creates_schema() -> color_eyre::Result<()> {
        let db = Database::open_in_memory()?;

        // Verify all four tables exist by querying sqlite_master
        let tables: Vec<String> = db
            .conn
            .prepare("SELECT name FROM sqlite_master WHERE type='table' AND name != 'sqlite_sequence' ORDER BY name")?
            .query_map([], |row| row.get(0))?
            .collect::<Result<_, _>>()?;

        assert_eq!(
            tables,
            vec!["children", "entities", "literals", "operations"]
        );
        Ok(())
    }
}
