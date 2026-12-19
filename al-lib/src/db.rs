use sqlx::{SqliteConnection, SqlitePool};

use crate::node::Node;
use crate::operator::{Arity, Operator};
use crate::symbol::{Symbol, SymbolError};

#[derive(Debug, thiserror::Error)]
pub enum Error {
    #[error(transparent)]
    Sqlx(#[from] sqlx::Error),
    #[error("nonexistent child entity: {0}")]
    NonexistentChild(i64),
    #[error("entity not found: {0}")]
    EntityNotFound(i64),
    #[error("no component: entity {0} is not any kind of node")]
    NoComponent(i64),
    #[error(
        "duplicate name {0}: each parameter of a function, and each name a let or each binds, must differ"
    )]
    DuplicateName(String),
    #[error(transparent)]
    InvalidSymbol(#[from] SymbolError),
    #[error("duplicate key {0}: each key of a table must differ")]
    DuplicateKey(String),
    #[error("empty body: a `{0}` needs at least one body expression")]
    EmptyBody(&'static str),
    #[error("empty each: an each must bind at least one name")]
    EmptyEach,
    #[error("wrong arity: `{op}` takes {arity}, got {actual}")]
    WrongOperatorArity {
        op: Operator,
        arity: Arity,
        actual: usize,
    },
    #[error("invalid operator: {0} (expected {ops})", ops = crate::operator::spellings())]
    InvalidOperator(String),
    #[error(
        "invalid set target: entity {target} is {} `{kind}` node, but set assigns to a `sym` or a `.` node",
        if kind.starts_with(['a', 'e', 'i', 'o', 'u']) { "an" } else { "a" }
    )]
    BadSetTarget { target: i64, kind: &'static str },
    #[error(
        "too few children: an if needs a condition and a branch, then any more condition and branch pairs, then an optional else; got {0} children"
    )]
    TooFewBranches(usize),
    #[error("too few children: `.` needs a table and at least one key")]
    MalformedDot,
    #[error("wrong arity: length takes exactly 1 operand, got {0}")]
    WrongLengthArity(usize),
    #[error("empty let: a let must bind at least one name")]
    EmptyLet,
    #[error(
        "this database was made by an al from before the Fennel subset, which this al doesn't support: its fn, let, and var nodes meant something else then (a let's names all saw each other, and a var was a reference). To port it, export each program with the older al that made it (`al --db FILE export ID`), rewrite the file in the Fennel-form kinds, start it with the line `{header}`, and import it into a new database.",
        header = crate::import::HEADER
    )]
    BeforeFennelSubset,
    #[error("malformed node: entity {0} has the wrong number of children or names for its kind")]
    MalformedNode(i64),
}

pub type Result<T> = std::result::Result<T, Error>;

/// For a node with no names.
const NO_NAMES: &[&str] = &[];

/// The schema's `PRAGMA user_version`. Every al before the Fennel subset
/// left it at 0; this one sets it when it creates the tables and refuses a
/// database with tables and any other version. 2 matches
/// [`crate::import::HEADER`]'s format, though the two can change apart.
pub const SCHEMA_VERSION: i64 = 2;

pub struct Database {
    pub(crate) pool: SqlitePool,
}

impl Database {
    pub async fn open(url: &str) -> Result<Self> {
        let pool = SqlitePool::connect(url).await?;
        let db = Self { pool };
        db.check_schema_version().await?;
        db.create_schema().await?;
        Ok(db)
    }

    pub async fn open_in_memory() -> Result<Self> {
        let pool = SqlitePool::connect("sqlite::memory:").await?;
        let db = Self { pool };
        db.check_schema_version().await?;
        db.create_schema().await?;
        Ok(db)
    }

    /// Refuses a database made by an al from before the Fennel subset.
    ///
    /// Such a database has tables and a `user_version` of 0, since no al
    /// set one before [`SCHEMA_VERSION`]. Its tables can't simply be
    /// ignored: the old `lets` table has the name the new let kind uses, so
    /// its recursive lets would read as sequential ones. A database with no
    /// tables is new, and [`Database::create_schema`] stamps it.
    async fn check_schema_version(&self) -> Result<()> {
        let version: i64 = sqlx::query_scalar("PRAGMA user_version")
            .fetch_one(&self.pool)
            .await?;
        if version == SCHEMA_VERSION {
            return Ok(());
        }
        let tables: i64 =
            sqlx::query_scalar("SELECT count(*) FROM sqlite_master WHERE type = 'table'")
                .fetch_one(&self.pool)
                .await?;
        if tables > 0 {
            return Err(Error::BeforeFennelSubset);
        }
        Ok(())
    }

    /// Creates the tables in one transaction, so a new database file costs
    /// one sync, not one per table.
    async fn create_schema(&self) -> Result<()> {
        sqlx::raw_sql(&format!(
            "PRAGMA foreign_keys = ON;

            BEGIN;

            CREATE TABLE IF NOT EXISTS entities (
                id INTEGER PRIMARY KEY AUTOINCREMENT
            );

            CREATE TABLE IF NOT EXISTS literals (
                entity_id INTEGER PRIMARY KEY REFERENCES entities(id),
                value INTEGER NOT NULL
            );

            CREATE TABLE IF NOT EXISTS booleans (
                entity_id INTEGER PRIMARY KEY REFERENCES entities(id),
                value INTEGER NOT NULL CHECK(value IN (0, 1))
            );

            CREATE TABLE IF NOT EXISTS conditionals (
                entity_id INTEGER PRIMARY KEY REFERENCES entities(id)
            );

            CREATE TABLE IF NOT EXISTS calls (
                entity_id INTEGER PRIMARY KEY REFERENCES entities(id)
            );

            CREATE TABLE IF NOT EXISTS strings (
                entity_id INTEGER PRIMARY KEY REFERENCES entities(id),
                value TEXT NOT NULL
            );

            CREATE TABLE IF NOT EXISTS lists (
                entity_id INTEGER PRIMARY KEY REFERENCES entities(id)
            );

            CREATE TABLE IF NOT EXISTS lengths (
                entity_id INTEGER PRIMARY KEY REFERENCES entities(id)
            );

            CREATE TABLE IF NOT EXISTS nils (
                entity_id INTEGER PRIMARY KEY REFERENCES entities(id)
            );

            CREATE TABLE IF NOT EXISTS syms (
                entity_id INTEGER PRIMARY KEY REFERENCES entities(id)
            );

            CREATE TABLE IF NOT EXISTS fns (
                entity_id INTEGER PRIMARY KEY REFERENCES entities(id),
                name TEXT
            );

            CREATE TABLE IF NOT EXISTS lets (
                entity_id INTEGER PRIMARY KEY REFERENCES entities(id)
            );

            CREATE TABLE IF NOT EXISTS dos (
                entity_id INTEGER PRIMARY KEY REFERENCES entities(id)
            );

            CREATE TABLE IF NOT EXISTS locals (
                entity_id INTEGER PRIMARY KEY REFERENCES entities(id)
            );

            CREATE TABLE IF NOT EXISTS vars (
                entity_id INTEGER PRIMARY KEY REFERENCES entities(id)
            );

            CREATE TABLE IF NOT EXISTS sets (
                entity_id INTEGER PRIMARY KEY REFERENCES entities(id)
            );

            CREATE TABLE IF NOT EXISTS eachs (
                entity_id INTEGER PRIMARY KEY REFERENCES entities(id)
            );

            CREATE TABLE IF NOT EXISTS fors (
                entity_id INTEGER PRIMARY KEY REFERENCES entities(id)
            );

            CREATE TABLE IF NOT EXISTS kv_tables (
                entity_id INTEGER PRIMARY KEY REFERENCES entities(id)
            );

            CREATE TABLE IF NOT EXISTS dots (
                entity_id INTEGER PRIMARY KEY REFERENCES entities(id)
            );

            CREATE TABLE IF NOT EXISTS operators (
                entity_id INTEGER PRIMARY KEY REFERENCES entities(id),
                operator TEXT NOT NULL CHECK(operator IN ('+', '-', '*', '/', '//', '%', '..', '=', 'not=', '<', '>', '<=', '>=', 'and', 'or', 'not'))
            );

            CREATE TABLE IF NOT EXISTS children (
                parent_id INTEGER NOT NULL REFERENCES entities(id),
                child_id INTEGER NOT NULL REFERENCES entities(id),
                position INTEGER NOT NULL,
                UNIQUE(parent_id, position)
            );

            CREATE TABLE IF NOT EXISTS names (
                entity_id INTEGER NOT NULL REFERENCES entities(id),
                position INTEGER NOT NULL,
                name TEXT NOT NULL,
                UNIQUE(entity_id, position)
            );

            PRAGMA user_version = {SCHEMA_VERSION};

            COMMIT;",
        ))
        .execute(&self.pool)
        .await?;
        Ok(())
    }

    pub async fn insert_literal(&self, value: i64) -> Result<i64> {
        let mut tx = self.pool.begin().await?;
        let entity_id = new_entity(&mut tx, &[], NO_NAMES).await?;
        sqlx::query("INSERT INTO literals (entity_id, value) VALUES (?, ?)")
            .bind(entity_id)
            .bind(value)
            .execute(&mut *tx)
            .await?;
        tx.commit().await?;
        Ok(entity_id)
    }

    pub async fn insert_bool(&self, value: bool) -> Result<i64> {
        let mut tx = self.pool.begin().await?;
        let entity_id = new_entity(&mut tx, &[], NO_NAMES).await?;
        sqlx::query("INSERT INTO booleans (entity_id, value) VALUES (?, ?)")
            .bind(entity_id)
            .bind(value as i64)
            .execute(&mut *tx)
            .await?;
        tx.commit().await?;
        Ok(entity_id)
    }

    pub async fn insert_if(
        &self,
        condition: i64,
        then_branch: i64,
        else_branch: i64,
    ) -> Result<i64> {
        self.insert_marked(
            "conditionals",
            &[condition, then_branch, else_branch],
            NO_NAMES,
        )
        .await
    }

    /// Inserts `(callee args...)`. The callee is any expression.
    pub async fn insert_call(&self, callee: i64, args: &[i64]) -> Result<i64> {
        let children: Vec<i64> = std::iter::once(callee)
            .chain(args.iter().copied())
            .collect();
        self.insert_marked("calls", &children, NO_NAMES).await
    }

    /// Inserts a string literal. Any text is allowed.
    pub async fn insert_string(&self, value: &str) -> Result<i64> {
        let mut tx = self.pool.begin().await?;
        let entity_id = new_entity(&mut tx, &[], NO_NAMES).await?;
        sqlx::query("INSERT INTO strings (entity_id, value) VALUES (?, ?)")
            .bind(entity_id)
            .bind(value)
            .execute(&mut *tx)
            .await?;
        tx.commit().await?;
        Ok(entity_id)
    }

    /// Inserts a sequence table of `elements`, `[a b c]`, in order. The
    /// list may be empty.
    pub async fn insert_list(&self, elements: &[i64]) -> Result<i64> {
        self.insert_marked("lists", elements, NO_NAMES).await
    }

    /// Inserts `(length x)`, the length of a sequence table or a string.
    pub async fn insert_length(&self, list: i64) -> Result<i64> {
        self.insert_marked("lengths", &[list], NO_NAMES).await
    }

    /// Inserts `(if c1 t1 c2 t2 ... else)`: one or more condition and
    /// branch pairs, then an optional else, as in Fennel. The three-child
    /// form is [`Database::insert_if`].
    pub async fn insert_if_branches(&self, children: &[i64]) -> Result<i64> {
        if children.len() < 2 {
            return Err(Error::TooFewBranches(children.len()));
        }
        self.insert_marked("conditionals", children, NO_NAMES).await
    }

    /// Inserts `nil`.
    pub async fn insert_nil(&self) -> Result<i64> {
        self.insert_marked("nils", &[], NO_NAMES).await
    }

    /// Inserts a symbol, such as `n` or `table.insert`, which refers to
    /// whatever binds it: a local, a parameter, or a Lua global. See
    /// [`crate::symbol`].
    pub async fn insert_sym(&self, name: &str) -> Result<i64> {
        let symbol = Symbol::reference(name)?;
        self.insert_marked("syms", &[], &[symbol]).await
    }

    /// Inserts Fennel's `(fn name [params...] body...)`. With a name, the
    /// function can call itself by it, and Fennel also binds the name in
    /// the enclosing scope.
    pub async fn insert_fn(
        &self,
        name: Option<&str>,
        params: &[&str],
        body: &[i64],
    ) -> Result<i64> {
        let name = name.map(Symbol::binding).transpose()?;
        let params = distinct_bindings(params)?;
        if body.is_empty() {
            return Err(Error::EmptyBody("fn"));
        }
        let mut tx = self.pool.begin().await?;
        let entity_id = new_entity(&mut tx, body, &params).await?;
        sqlx::query("INSERT INTO fns (entity_id, name) VALUES (?, ?)")
            .bind(entity_id)
            .bind(name.as_ref().map(Symbol::as_str))
            .execute(&mut *tx)
            .await?;
        tx.commit().await?;
        Ok(entity_id)
    }

    /// Inserts Fennel's `(let [name value ...] body...)`. Bindings are
    /// sequential: each value sees the names bound before it, and the body
    /// sees them all.
    pub async fn insert_let(&self, bindings: &[(&str, i64)], body: &[i64]) -> Result<i64> {
        if bindings.is_empty() {
            return Err(Error::EmptyLet);
        }
        if body.is_empty() {
            return Err(Error::EmptyBody("let"));
        }
        let names: Vec<&str> = bindings.iter().map(|(name, _)| *name).collect();
        let names = distinct_bindings(&names)?;
        let children: Vec<i64> = bindings
            .iter()
            .map(|(_, value)| *value)
            .chain(body.iter().copied())
            .collect();
        self.insert_marked("lets", &children, &names).await
    }

    /// Inserts `(do body...)`.
    pub async fn insert_do(&self, body: &[i64]) -> Result<i64> {
        if body.is_empty() {
            return Err(Error::EmptyBody("do"));
        }
        self.insert_marked("dos", body, NO_NAMES).await
    }

    /// Inserts `(local name value)`.
    pub async fn insert_local(&self, name: &str, value: i64) -> Result<i64> {
        let name = Symbol::binding(name)?;
        self.insert_marked("locals", &[value], &[name]).await
    }

    /// Inserts Fennel's `(var name value)`, a local that `set` can change.
    pub async fn insert_var(&self, name: &str, value: i64) -> Result<i64> {
        let name = Symbol::binding(name)?;
        self.insert_marked("vars", &[value], &[name]).await
    }

    /// Inserts `(set target value)`. The target is a `sym` (a var, or a
    /// field through a multi-symbol such as `t.x`) or a `.` node.
    pub async fn insert_set(&self, target: i64, value: i64) -> Result<i64> {
        self.check_set_target(target).await?;
        self.insert_marked("sets", &[target, value], NO_NAMES).await
    }

    /// Fails unless `target` can be assigned to by `set`.
    pub(crate) async fn check_set_target(&self, target: i64) -> Result<()> {
        let node = match self.node(target).await {
            Err(Error::EntityNotFound(id)) => return Err(Error::NonexistentChild(id)),
            other => other?,
        };
        match node {
            Node::Sym(_) | Node::Dot { .. } => Ok(()),
            other => Err(Error::BadSetTarget {
                target,
                kind: other.kind_name(),
            }),
        }
    }

    /// Inserts `(each [names... iterator] body...)`, such as
    /// `(each [i v (ipairs xs)] ...)`.
    pub async fn insert_each(&self, names: &[&str], iterator: i64, body: &[i64]) -> Result<i64> {
        if names.is_empty() {
            return Err(Error::EmptyEach);
        }
        if body.is_empty() {
            return Err(Error::EmptyBody("each"));
        }
        let names = distinct_bindings(names)?;
        let children: Vec<i64> = std::iter::once(iterator)
            .chain(body.iter().copied())
            .collect();
        self.insert_marked("eachs", &children, &names).await
    }

    /// Inserts `(for [name start stop step] body...)`. The step is always
    /// stored, so a loop that counts by one has a step of 1.
    pub async fn insert_for(
        &self,
        name: &str,
        start: i64,
        stop: i64,
        step: i64,
        body: &[i64],
    ) -> Result<i64> {
        let name = Symbol::binding(name)?;
        if body.is_empty() {
            return Err(Error::EmptyBody("for"));
        }
        let children: Vec<i64> = [start, stop, step]
            .into_iter()
            .chain(body.iter().copied())
            .collect();
        self.insert_marked("fors", &children, &[name]).await
    }

    /// Inserts a key-value table, `{:key value ...}`. Keys are strings,
    /// any text, and must differ; the table may be empty.
    pub async fn insert_table(&self, entries: &[(&str, i64)]) -> Result<i64> {
        let mut keys: Vec<&str> = Vec::with_capacity(entries.len());
        for (key, _) in entries {
            if keys.contains(key) {
                return Err(Error::DuplicateKey(crate::strings::fennel_string(key)));
            }
            keys.push(key);
        }
        let values: Vec<i64> = entries.iter().map(|(_, value)| *value).collect();
        self.insert_marked("kv_tables", &values, &keys).await
    }

    /// Inserts `(. table key...)`, which reads `table[key]`, then that
    /// value's next key, and so on. Keys are any expressions.
    pub async fn insert_dot(&self, table: i64, keys: &[i64]) -> Result<i64> {
        if keys.is_empty() {
            return Err(Error::MalformedDot);
        }
        let children: Vec<i64> = std::iter::once(table).chain(keys.iter().copied()).collect();
        self.insert_marked("dots", &children, NO_NAMES).await
    }

    /// Inserts a Fennel operator, such as `(+ a b c)` or `(not= a b)`, on
    /// the given operands. See [`crate::operator`]. `length` inserts the
    /// `length` kind.
    pub async fn insert_op(&self, op: &str, operands: &[i64]) -> Result<i64> {
        if op == "length" {
            let [list] = operands else {
                return Err(Error::WrongLengthArity(operands.len()));
            };
            return self.insert_length(*list).await;
        }
        let op: Operator = op
            .parse()
            .map_err(|_| Error::InvalidOperator(op.to_string()))?;
        check_operator_arity(op, operands.len())?;
        let mut tx = self.pool.begin().await?;
        let entity_id = new_entity(&mut tx, operands, NO_NAMES).await?;
        sqlx::query("INSERT INTO operators (entity_id, operator) VALUES (?, ?)")
            .bind(entity_id)
            .bind(op.as_str())
            .execute(&mut *tx)
            .await?;
        tx.commit().await?;
        Ok(entity_id)
    }

    /// Inserts a node whose kind is a marker table with no columns of its own.
    async fn insert_marked<S: AsRef<str>>(
        &self,
        table: &str,
        children: &[i64],
        names: &[S],
    ) -> Result<i64> {
        let mut tx = self.pool.begin().await?;
        let entity_id = new_entity(&mut tx, children, names).await?;
        // `table` is always one of this module's literal table names.
        sqlx::query(&format!("INSERT INTO {table} (entity_id) VALUES (?)"))
            .bind(entity_id)
            .execute(&mut *tx)
            .await?;
        tx.commit().await?;
        Ok(entity_id)
    }
}

pub(crate) fn check_operator_arity(op: Operator, count: usize) -> Result<()> {
    if op.arity().allows(count) {
        Ok(())
    } else {
        Err(Error::WrongOperatorArity {
            op,
            arity: op.arity(),
            actual: count,
        })
    }
}

/// Creates an entity with the given positional children and names, after
/// checking that every child exists. `names` holds a node's ordered
/// strings: names, symbols, or a table's keys, depending on its kind.
async fn new_entity<S: AsRef<str>>(
    conn: &mut SqliteConnection,
    children: &[i64],
    names: &[S],
) -> Result<i64> {
    for &child_id in children {
        let exists: Option<i64> = sqlx::query_scalar("SELECT id FROM entities WHERE id = ?")
            .bind(child_id)
            .fetch_optional(&mut *conn)
            .await?;
        if exists.is_none() {
            return Err(Error::NonexistentChild(child_id));
        }
    }

    sqlx::query("INSERT INTO entities DEFAULT VALUES")
        .execute(&mut *conn)
        .await?;
    let entity_id: i64 = sqlx::query_scalar("SELECT last_insert_rowid()")
        .fetch_one(&mut *conn)
        .await?;

    for (position, &child_id) in children.iter().enumerate() {
        sqlx::query("INSERT INTO children (parent_id, child_id, position) VALUES (?, ?, ?)")
            .bind(entity_id)
            .bind(child_id)
            .bind(position as i64)
            .execute(&mut *conn)
            .await?;
    }
    for (position, name) in names.iter().enumerate() {
        sqlx::query("INSERT INTO names (entity_id, position, name) VALUES (?, ?, ?)")
            .bind(entity_id)
            .bind(position as i64)
            .bind(name.as_ref())
            .execute(&mut *conn)
            .await?;
    }
    Ok(entity_id)
}

/// Parses names that a Fennel form binds, which must differ.
pub(crate) fn distinct_bindings(names: &[&str]) -> Result<Vec<Symbol>> {
    let mut out: Vec<Symbol> = Vec::with_capacity(names.len());
    for s in names {
        let symbol = Symbol::binding(s)?;
        if out.contains(&symbol) {
            return Err(Error::DuplicateName(symbol.to_string()));
        }
        out.push(symbol);
    }
    Ok(out)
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
            vec![
                "booleans",
                "calls",
                "children",
                "conditionals",
                "dos",
                "dots",
                "eachs",
                "entities",
                "fns",
                "fors",
                "kv_tables",
                "lengths",
                "lets",
                "lists",
                "literals",
                "locals",
                "names",
                "nils",
                "operators",
                "sets",
                "strings",
                "syms",
                "vars"
            ]
        );
        Ok(())
    }

    /// A database with tables but no schema version, as every al before the
    /// Fennel subset made, is refused before any table is created. A new
    /// one is stamped with the version and opens again. (al-cli's
    /// old_formats.rs opens a real one.)
    #[tokio::test]
    async fn open_refuses_a_database_from_before_the_fennel_subset() -> Result<()> {
        let url = "sqlite:file:before-fennel?mode=memory&cache=shared";
        let old = SqlitePool::connect(url).await?;
        sqlx::raw_sql("CREATE TABLE lets (entity_id INTEGER PRIMARY KEY)")
            .execute(&old)
            .await?;
        assert!(matches!(
            Database::open(url).await,
            Err(Error::BeforeFennelSubset)
        ));
        let tables: i64 = sqlx::query_scalar("SELECT count(*) FROM sqlite_master")
            .fetch_one(&old)
            .await?;
        assert_eq!(tables, 1);

        let url = "sqlite:file:after-fennel?mode=memory&cache=shared";
        let new = Database::open(url).await?;
        let version: i64 = sqlx::query_scalar("PRAGMA user_version")
            .fetch_one(&new.pool)
            .await?;
        assert_eq!(version, SCHEMA_VERSION);
        new.insert_literal(1).await?;
        assert_eq!(Database::open(url).await?.insert_literal(2).await?, 2);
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

    #[tokio::test]
    async fn insert_op_with_two_literals() -> Result<()> {
        let db = Database::open_in_memory().await?;
        let a = db.insert_literal(1).await?;
        let b = db.insert_literal(2).await?;
        let op = db.insert_op("+", &[a, b]).await?;
        assert_eq!(op, 3);
        assert_eq!(
            db.node(op).await?,
            Node::Operator {
                op: Operator::Add,
                operands: vec![a, b]
            }
        );
        Ok(())
    }

    #[tokio::test]
    async fn insert_op_rejects_nonexistent_child() -> Result<()> {
        let db = Database::open_in_memory().await?;
        let a = db.insert_literal(1).await?;
        assert!(matches!(
            db.insert_op("+", &[a, 999]).await,
            Err(Error::NonexistentChild(999))
        ));
        Ok(())
    }

    #[tokio::test]
    async fn insert_bool_returns_entity_id() -> Result<()> {
        let db = Database::open_in_memory().await?;
        let id = db.insert_bool(true).await?;
        assert_eq!(id, 1);
        Ok(())
    }

    #[tokio::test]
    async fn insert_bool_stores_value() -> Result<()> {
        let db = Database::open_in_memory().await?;
        let id = db.insert_bool(false).await?;

        let value: i64 = sqlx::query_scalar("SELECT value FROM booleans WHERE entity_id = ?")
            .bind(id)
            .fetch_one(&db.pool)
            .await?;

        assert_eq!(value, 0);
        Ok(())
    }

    #[tokio::test]
    async fn insert_if_returns_entity_id() -> Result<()> {
        let db = Database::open_in_memory().await?;
        let cond = db.insert_bool(true).await?;
        let then_branch = db.insert_literal(1).await?;
        let else_branch = db.insert_literal(0).await?;
        let id = db.insert_if(cond, then_branch, else_branch).await?;
        assert_eq!(id, 4);
        Ok(())
    }

    #[tokio::test]
    async fn insert_if_rejects_nonexistent_child() -> Result<()> {
        let db = Database::open_in_memory().await?;
        let cond = db.insert_bool(true).await?;
        let then_branch = db.insert_literal(1).await?;
        let result = db.insert_if(cond, then_branch, 999).await;
        assert!(matches!(result, Err(Error::NonexistentChild(999))));
        Ok(())
    }

    async fn stored_names(db: &Database, id: i64) -> Vec<String> {
        sqlx::query_scalar("SELECT name FROM names WHERE entity_id = ? ORDER BY position")
            .bind(id)
            .fetch_all(&db.pool)
            .await
            .unwrap()
    }

    #[tokio::test]
    async fn insert_fn_stores_params_in_order() -> Result<()> {
        let db = Database::open_in_memory().await?;
        let body = db.insert_sym("acc").await?;
        let f = db.insert_fn(None, &["xs", "acc"], &[body]).await?;
        assert_eq!(stored_names(&db, f).await, ["xs", "acc"]);
        assert_eq!(stored_names(&db, body).await, ["acc"]);
        Ok(())
    }

    #[tokio::test]
    async fn insert_fn_allows_no_params() -> Result<()> {
        let db = Database::open_in_memory().await?;
        let body = db.insert_literal(1).await?;
        let f = db.insert_fn(None, &[], &[body]).await?;
        assert_eq!(stored_names(&db, f).await, Vec::<String>::new());
        Ok(())
    }

    #[tokio::test]
    async fn insert_fn_rejects_duplicate_params() -> Result<()> {
        let db = Database::open_in_memory().await?;
        let body = db.insert_literal(1).await?;
        let result = db.insert_fn(None, &["x", "y", "x"], &[body]).await;
        assert!(matches!(result, Err(Error::DuplicateName(n)) if n.as_str() == "x"));
        Ok(())
    }

    #[tokio::test]
    async fn insert_fn_rejects_invalid_param() -> Result<()> {
        let db = Database::open_in_memory().await?;
        let body = db.insert_literal(1).await?;
        let result = db.insert_fn(None, &["ok", "2x"], &[body]).await;
        assert!(matches!(result, Err(Error::InvalidSymbol(_))));
        Ok(())
    }

    #[tokio::test]
    async fn insert_fn_rejects_nonexistent_body() -> Result<()> {
        let db = Database::open_in_memory().await?;
        let result = db.insert_fn(None, &["x"], &[999]).await;
        assert!(matches!(result, Err(Error::NonexistentChild(999))));
        Ok(())
    }

    #[tokio::test]
    async fn insert_sym_rejects_syntax_literals_and_malformed_symbols() -> Result<()> {
        let db = Database::open_in_memory().await?;
        for bad in ["let", "true", "2x", ""] {
            assert!(
                matches!(db.insert_sym(bad).await, Err(Error::InvalidSymbol(_))),
                "{bad:?}"
            );
        }
        // Nothing was inserted for the rejected symbols.
        let count: i64 = sqlx::query_scalar("SELECT count(*) FROM entities")
            .fetch_one(&db.pool)
            .await?;
        assert_eq!(count, 0);
        Ok(())
    }

    #[tokio::test]
    async fn insert_call_rejects_nonexistent_children() -> Result<()> {
        let db = Database::open_in_memory().await?;
        let f = db.insert_sym("f").await?;
        assert!(matches!(
            db.insert_call(999, &[f]).await,
            Err(Error::NonexistentChild(999))
        ));
        assert!(matches!(
            db.insert_call(f, &[998]).await,
            Err(Error::NonexistentChild(998))
        ));
        Ok(())
    }

    #[tokio::test]
    async fn insert_let_stores_values_then_body() -> Result<()> {
        let db = Database::open_in_memory().await?;
        let a = db.insert_literal(1).await?;
        let b = db.insert_literal(2).await?;
        let body = db.insert_sym("a").await?;
        let id = db.insert_let(&[("a", a), ("b", b)], &[body]).await?;
        assert_eq!(stored_names(&db, id).await, ["a", "b"]);
        let children: Vec<i64> = sqlx::query_scalar(
            "SELECT child_id FROM children WHERE parent_id = ? ORDER BY position",
        )
        .bind(id)
        .fetch_all(&db.pool)
        .await?;
        assert_eq!(children, [a, b, body]);
        Ok(())
    }

    #[tokio::test]
    async fn insert_let_rejects_nonexistent_value() -> Result<()> {
        let db = Database::open_in_memory().await?;
        let body = db.insert_literal(1).await?;
        let result = db.insert_let(&[("a", 999)], &[body]).await;
        assert!(matches!(result, Err(Error::NonexistentChild(999))));
        Ok(())
    }

    #[tokio::test]
    async fn insert_list_kinds_reject_bad_input() -> Result<()> {
        let db = Database::open_in_memory().await?;
        let one = db.insert_literal(1).await?;
        assert!(matches!(
            db.insert_list(&[one, 999]).await,
            Err(Error::NonexistentChild(999))
        ));
        assert!(matches!(
            db.insert_dot(one, &[999]).await,
            Err(Error::NonexistentChild(999))
        ));
        assert!(matches!(
            db.insert_length(999).await,
            Err(Error::NonexistentChild(999))
        ));
        assert!(matches!(
            db.insert_table(&[("kind", 999)]).await,
            Err(Error::NonexistentChild(999))
        ));
        Ok(())
    }

    #[tokio::test]
    async fn fennel_form_inserts_check_their_shape() -> Result<()> {
        let db = Database::open_in_memory().await?;
        let one = db.insert_literal(1).await?;
        let macro_name =
            |r: Result<i64>| matches!(r, Err(Error::InvalidSymbol(SymbolError::Macro(_))));
        assert!(macro_name(db.insert_sym("macro").await));
        assert!(macro_name(db.insert_sym("import-macros").await));
        assert!(macro_name(db.insert_fn(Some("macros"), &[], &[one]).await));
        assert!(macro_name(
            db.insert_fn(None, &["eval-compiler"], &[one]).await
        ));
        assert!(macro_name(db.insert_let(&[("macro", one)], &[one]).await));
        assert!(macro_name(db.insert_local("macro", one).await));
        assert!(macro_name(db.insert_var("macro", one).await));
        assert!(macro_name(db.insert_each(&["macro"], one, &[one]).await));
        assert!(macro_name(
            db.insert_for("macro", one, one, one, &[one]).await
        ));

        assert!(matches!(
            db.insert_fn(None, &[], &[]).await,
            Err(Error::EmptyBody("fn"))
        ));
        assert!(matches!(
            db.insert_let(&[], &[one]).await,
            Err(Error::EmptyLet)
        ));
        assert!(matches!(
            db.insert_do(&[]).await,
            Err(Error::EmptyBody("do"))
        ));
        assert!(matches!(
            db.insert_each(&[], one, &[one]).await,
            Err(Error::EmptyEach)
        ));
        assert!(matches!(
            db.insert_let(&[("a", one), ("a", one)], &[one]).await,
            Err(Error::DuplicateName(_))
        ));
        assert!(matches!(
            db.insert_local("a.b", one).await,
            Err(Error::InvalidSymbol(SymbolError::MultiSymbol(_)))
        ));
        assert!(matches!(
            db.insert_table(&[("k", one), ("k", one)]).await,
            Err(Error::DuplicateKey(_))
        ));
        assert!(matches!(
            db.insert_dot(one, &[]).await,
            Err(Error::MalformedDot)
        ));
        assert!(matches!(
            db.insert_set(one, one).await,
            Err(Error::BadSetTarget { kind: "int", .. })
        ));
        assert!(matches!(
            db.insert_set(999, one).await,
            Err(Error::NonexistentChild(999))
        ));
        assert!(matches!(
            db.insert_if_branches(&[one]).await,
            Err(Error::TooFewBranches(1))
        ));
        assert!(matches!(
            db.insert_op("==", &[one, one]).await,
            Err(Error::InvalidOperator(_))
        ));
        assert!(matches!(
            db.insert_op("%", &[one, one, one]).await,
            Err(Error::WrongOperatorArity { .. })
        ));
        assert!(matches!(
            db.insert_op("length", &[one, one]).await,
            Err(Error::WrongLengthArity(2))
        ));
        let err = db.insert_op("+", &[one]).await.unwrap_err();
        assert_eq!(
            err.to_string(),
            "wrong arity: `+` takes at least 2 operands, got 1"
        );

        // `length` through insert_op is the shared length kind.
        let xs = db.insert_sym("xs").await?;
        let length = db.insert_op("length", &[xs]).await?;
        assert_eq!(db.node(length).await?, Node::Length(xs));
        Ok(())
    }
}
