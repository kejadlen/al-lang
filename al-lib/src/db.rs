use std::fmt;

use sqlx::SqlitePool;

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Operator {
    Add,
    Sub,
    Mul,
    Div,
    Eq,
    Ne,
    Lt,
    Gt,
    Le,
    Ge,
}

impl std::str::FromStr for Operator {
    type Err = ();

    fn from_str(s: &str) -> std::result::Result<Self, Self::Err> {
        match s {
            "+" => Ok(Self::Add),
            "-" => Ok(Self::Sub),
            "*" => Ok(Self::Mul),
            "/" => Ok(Self::Div),
            "==" => Ok(Self::Eq),
            "!=" => Ok(Self::Ne),
            "<" => Ok(Self::Lt),
            ">" => Ok(Self::Gt),
            "<=" => Ok(Self::Le),
            ">=" => Ok(Self::Ge),
            _ => Err(()),
        }
    }
}

impl Operator {
    fn as_str(self) -> &'static str {
        match self {
            Self::Add => "+",
            Self::Sub => "-",
            Self::Mul => "*",
            Self::Div => "/",
            Self::Eq => "==",
            Self::Ne => "!=",
            Self::Lt => "<",
            Self::Gt => ">",
            Self::Le => "<=",
            Self::Ge => ">=",
        }
    }

    fn is_comparison(self) -> bool {
        matches!(
            self,
            Self::Eq | Self::Ne | Self::Lt | Self::Gt | Self::Le | Self::Ge
        )
    }
}

impl fmt::Display for Operator {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        f.write_str(self.as_str())
    }
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub enum Value {
    Integer(i64),
    Boolean(bool),
}

impl fmt::Display for Value {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Value::Integer(n) => write!(f, "{}", n),
            Value::Boolean(b) => write!(f, "{}", b),
        }
    }
}

impl Value {
    fn as_integer(&self) -> Result<i64> {
        match self {
            Value::Integer(n) => Ok(*n),
            Value::Boolean(_) => Err(Error::TypeError {
                expected: "integer",
                got: "boolean",
            }),
        }
    }

    fn as_boolean(&self) -> Result<bool> {
        match self {
            Value::Boolean(b) => Ok(*b),
            Value::Integer(_) => Err(Error::TypeError {
                expected: "boolean",
                got: "integer",
            }),
        }
    }
}

#[derive(Debug, thiserror::Error)]
pub enum Error {
    #[error(transparent)]
    Sqlx(#[from] sqlx::Error),
    #[error("invalid operator: {0}")]
    InvalidOperator(String),
    #[error("wrong arity: operator {operator} requires {expected} operands, got {actual}")]
    WrongArity {
        operator: Operator,
        expected: usize,
        actual: usize,
    },
    #[error("nonexistent child entity: {0}")]
    NonexistentChild(i64),
    #[error("entity not found: {0}")]
    EntityNotFound(i64),
    #[error("no component: entity {0} has no literal or operation component")]
    NoComponent(i64),
    #[error("division by zero")]
    DivisionByZero,
    #[error("type error: expected {expected}, got {got}")]
    TypeError {
        expected: &'static str,
        got: &'static str,
    },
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

            CREATE TABLE IF NOT EXISTS booleans (
                entity_id INTEGER PRIMARY KEY REFERENCES entities(id),
                value INTEGER NOT NULL CHECK(value IN (0, 1))
            );

            CREATE TABLE IF NOT EXISTS conditionals (
                entity_id INTEGER PRIMARY KEY REFERENCES entities(id)
            );

            CREATE TABLE IF NOT EXISTS operations (
                entity_id INTEGER PRIMARY KEY REFERENCES entities(id),
                operator TEXT NOT NULL CHECK(operator IN ('+', '-', '*', '/', '==', '!=', '<', '>', '<=', '>='))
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

    pub async fn insert_bool(&self, value: bool) -> Result<i64> {
        let mut tx = self.pool.begin().await?;

        sqlx::query("INSERT INTO entities DEFAULT VALUES")
            .execute(&mut *tx)
            .await?;

        let entity_id: i64 = sqlx::query_scalar("SELECT last_insert_rowid()")
            .fetch_one(&mut *tx)
            .await?;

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
        let child_ids = [condition, then_branch, else_branch];

        let mut tx = self.pool.begin().await?;

        // Validate all child IDs exist
        for &child_id in &child_ids {
            let exists: Option<i64> = sqlx::query_scalar("SELECT id FROM entities WHERE id = ?")
                .bind(child_id)
                .fetch_optional(&mut *tx)
                .await?;

            if exists.is_none() {
                return Err(Error::NonexistentChild(child_id));
            }
        }

        // Create entity
        sqlx::query("INSERT INTO entities DEFAULT VALUES")
            .execute(&mut *tx)
            .await?;

        let entity_id: i64 = sqlx::query_scalar("SELECT last_insert_rowid()")
            .fetch_one(&mut *tx)
            .await?;

        // Create conditional component
        sqlx::query("INSERT INTO conditionals (entity_id) VALUES (?)")
            .bind(entity_id)
            .execute(&mut *tx)
            .await?;

        // Create child relationships
        for (position, &child_id) in child_ids.iter().enumerate() {
            sqlx::query("INSERT INTO children (parent_id, child_id, position) VALUES (?, ?, ?)")
                .bind(entity_id)
                .bind(child_id)
                .bind(position as i64)
                .execute(&mut *tx)
                .await?;
        }

        tx.commit().await?;

        Ok(entity_id)
    }

    pub async fn insert_operation(&self, operator: &str, children: &[i64]) -> Result<i64> {
        let op: Operator = operator
            .parse()
            .map_err(|_| Error::InvalidOperator(operator.to_string()))?;

        // All operators require exactly 2 operands
        if children.len() != 2 {
            return Err(Error::WrongArity {
                operator: op,
                expected: 2,
                actual: children.len(),
            });
        }

        let mut tx = self.pool.begin().await?;

        // Validate all child IDs exist
        for &child_id in children {
            let exists: Option<i64> = sqlx::query_scalar("SELECT id FROM entities WHERE id = ?")
                .bind(child_id)
                .fetch_optional(&mut *tx)
                .await?;

            if exists.is_none() {
                return Err(Error::NonexistentChild(child_id));
            }
        }

        // Create entity
        sqlx::query("INSERT INTO entities DEFAULT VALUES")
            .execute(&mut *tx)
            .await?;

        let entity_id: i64 = sqlx::query_scalar("SELECT last_insert_rowid()")
            .fetch_one(&mut *tx)
            .await?;

        // Create operation component
        sqlx::query("INSERT INTO operations (entity_id, operator) VALUES (?, ?)")
            .bind(entity_id)
            .bind(operator)
            .execute(&mut *tx)
            .await?;

        // Create child relationships
        for (position, &child_id) in children.iter().enumerate() {
            sqlx::query("INSERT INTO children (parent_id, child_id, position) VALUES (?, ?, ?)")
                .bind(entity_id)
                .bind(child_id)
                .bind(position as i64)
                .execute(&mut *tx)
                .await?;
        }

        tx.commit().await?;

        Ok(entity_id)
    }

    pub async fn eval(&self, entity_id: i64) -> Result<Value> {
        // Try to fetch literal value
        let literal_value: Option<i64> =
            sqlx::query_scalar("SELECT value FROM literals WHERE entity_id = ?")
                .bind(entity_id)
                .fetch_optional(&self.pool)
                .await?;

        if let Some(value) = literal_value {
            return Ok(Value::Integer(value));
        }

        // Try to fetch boolean value
        let boolean_value: Option<i64> =
            sqlx::query_scalar("SELECT value FROM booleans WHERE entity_id = ?")
                .bind(entity_id)
                .fetch_optional(&self.pool)
                .await?;

        if let Some(value) = boolean_value {
            return Ok(Value::Boolean(value != 0));
        }

        // Try to fetch operation
        let operator: Option<String> =
            sqlx::query_scalar("SELECT operator FROM operations WHERE entity_id = ?")
                .bind(entity_id)
                .fetch_optional(&self.pool)
                .await?;

        if let Some(op_str) = operator {
            let op: Operator = op_str.parse().map_err(|_| Error::InvalidOperator(op_str))?;

            // Get children ordered by position
            let children: Vec<i64> = sqlx::query_scalar(
                "SELECT child_id FROM children WHERE parent_id = ? ORDER BY position",
            )
            .bind(entity_id)
            .fetch_all(&self.pool)
            .await?;

            // Recursively eval each child
            let mut values = Vec::new();
            for child_id in children {
                let value = Box::pin(self.eval(child_id)).await?.as_integer()?;
                values.push(value);
            }

            // Apply the operator
            if op.is_comparison() {
                let result = match op {
                    Operator::Eq => values[0] == values[1],
                    Operator::Ne => values[0] != values[1],
                    Operator::Lt => values[0] < values[1],
                    Operator::Gt => values[0] > values[1],
                    Operator::Le => values[0] <= values[1],
                    Operator::Ge => values[0] >= values[1],
                    _ => unreachable!(),
                };
                Ok(Value::Boolean(result))
            } else {
                match op {
                    Operator::Add => Ok(Value::Integer(values[0] + values[1])),
                    Operator::Sub => Ok(Value::Integer(values[0] - values[1])),
                    Operator::Mul => Ok(Value::Integer(values[0] * values[1])),
                    Operator::Div => {
                        if values[1] == 0 {
                            Err(Error::DivisionByZero)
                        } else {
                            Ok(Value::Integer(values[0] / values[1]))
                        }
                    }
                    _ => unreachable!(),
                }
            }
        } else {
            // Try to fetch conditional
            let is_conditional: Option<i64> =
                sqlx::query_scalar("SELECT entity_id FROM conditionals WHERE entity_id = ?")
                    .bind(entity_id)
                    .fetch_optional(&self.pool)
                    .await?;

            if is_conditional.is_some() {
                // Get children ordered by position
                let children: Vec<i64> = sqlx::query_scalar(
                    "SELECT child_id FROM children WHERE parent_id = ? ORDER BY position",
                )
                .bind(entity_id)
                .fetch_all(&self.pool)
                .await?;

                // Evaluate condition (position 0)
                let condition = Box::pin(self.eval(children[0])).await?.as_boolean()?;

                // Evaluate only the chosen branch
                if condition {
                    return Box::pin(self.eval(children[1])).await;
                } else {
                    return Box::pin(self.eval(children[2])).await;
                }
            }

            // Check if entity exists
            let entity_exists: Option<i64> =
                sqlx::query_scalar("SELECT id FROM entities WHERE id = ?")
                    .bind(entity_id)
                    .fetch_optional(&self.pool)
                    .await?;

            if entity_exists.is_none() {
                return Err(Error::EntityNotFound(entity_id));
            }

            // Entity exists but has no literal or operation component
            Err(Error::NoComponent(entity_id))
        }
    }

    pub async fn show(&self, entity_id: i64) -> Result<String> {
        // Try to fetch literal value
        let literal_value: Option<i64> =
            sqlx::query_scalar("SELECT value FROM literals WHERE entity_id = ?")
                .bind(entity_id)
                .fetch_optional(&self.pool)
                .await?;

        if let Some(value) = literal_value {
            return Ok(value.to_string());
        }

        // Try to fetch boolean value
        let boolean_value: Option<i64> =
            sqlx::query_scalar("SELECT value FROM booleans WHERE entity_id = ?")
                .bind(entity_id)
                .fetch_optional(&self.pool)
                .await?;

        if let Some(value) = boolean_value {
            return Ok(if value != 0 { "true" } else { "false" }.to_string());
        }

        // Try to fetch operation
        let operator: Option<String> =
            sqlx::query_scalar("SELECT operator FROM operations WHERE entity_id = ?")
                .bind(entity_id)
                .fetch_optional(&self.pool)
                .await?;

        if let Some(op) = operator {
            // Get children ordered by position
            let children: Vec<i64> = sqlx::query_scalar(
                "SELECT child_id FROM children WHERE parent_id = ? ORDER BY position",
            )
            .bind(entity_id)
            .fetch_all(&self.pool)
            .await?;

            // Recursively show each child
            let mut child_strs = Vec::new();
            for child_id in children {
                let child_str = Box::pin(self.show(child_id)).await?;
                child_strs.push(child_str);
            }

            // Build the operation string
            Ok(format!("({} {})", op, child_strs.join(" ")))
        } else {
            // Try to fetch conditional
            let is_conditional: Option<i64> =
                sqlx::query_scalar("SELECT entity_id FROM conditionals WHERE entity_id = ?")
                    .bind(entity_id)
                    .fetch_optional(&self.pool)
                    .await?;

            if is_conditional.is_some() {
                let children: Vec<i64> = sqlx::query_scalar(
                    "SELECT child_id FROM children WHERE parent_id = ? ORDER BY position",
                )
                .bind(entity_id)
                .fetch_all(&self.pool)
                .await?;

                let cond_str = Box::pin(self.show(children[0])).await?;
                let then_str = Box::pin(self.show(children[1])).await?;
                let else_str = Box::pin(self.show(children[2])).await?;

                return Ok(format!("(if {} {} {})", cond_str, then_str, else_str));
            }

            // Check if entity exists
            let entity_exists: Option<i64> =
                sqlx::query_scalar("SELECT id FROM entities WHERE id = ?")
                    .bind(entity_id)
                    .fetch_optional(&self.pool)
                    .await?;

            if entity_exists.is_none() {
                return Err(Error::EntityNotFound(entity_id));
            }

            // Entity exists but has no literal or operation component
            Err(Error::NoComponent(entity_id))
        }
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
            vec![
                "booleans",
                "children",
                "conditionals",
                "entities",
                "literals",
                "operations"
            ]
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

    #[tokio::test]
    async fn insert_operation_with_two_literals() -> Result<()> {
        let db = Database::open_in_memory().await?;
        let a = db.insert_literal(1).await?;
        let b = db.insert_literal(2).await?;
        let op = db.insert_operation("+", &[a, b]).await?;
        assert_eq!(op, 3);
        Ok(())
    }

    #[tokio::test]
    async fn insert_operation_rejects_wrong_arity() -> Result<()> {
        let db = Database::open_in_memory().await?;
        let a = db.insert_literal(1).await?;
        let result = db.insert_operation("+", &[a]).await;
        assert!(result.is_err());
        Ok(())
    }

    #[tokio::test]
    async fn insert_operation_rejects_three_operands() -> Result<()> {
        let db = Database::open_in_memory().await?;
        let a = db.insert_literal(1).await?;
        let b = db.insert_literal(2).await?;
        let c = db.insert_literal(3).await?;
        let result = db.insert_operation("+", &[a, b, c]).await;
        assert!(result.is_err());
        Ok(())
    }

    #[tokio::test]
    async fn insert_operation_rejects_nonexistent_child() -> Result<()> {
        let db = Database::open_in_memory().await?;
        let a = db.insert_literal(1).await?;
        let result = db.insert_operation("+", &[a, 999]).await;
        assert!(result.is_err());
        Ok(())
    }

    #[tokio::test]
    async fn insert_operation_rejects_invalid_operator() -> Result<()> {
        let db = Database::open_in_memory().await?;
        let a = db.insert_literal(1).await?;
        let b = db.insert_literal(2).await?;
        let result = db.insert_operation("%", &[a, b]).await;
        assert!(result.is_err());
        Ok(())
    }

    #[tokio::test]
    async fn eval_literal() -> Result<()> {
        let db = Database::open_in_memory().await?;
        let id = db.insert_literal(42).await?;
        assert_eq!(db.eval(id).await?, Value::Integer(42));
        Ok(())
    }

    #[tokio::test]
    async fn eval_nonexistent_entity() -> Result<()> {
        let db = Database::open_in_memory().await?;
        let result = db.eval(999).await;
        assert!(result.is_err());
        Ok(())
    }

    #[tokio::test]
    async fn eval_addition() -> Result<()> {
        let db = Database::open_in_memory().await?;
        let a = db.insert_literal(3).await?;
        let b = db.insert_literal(4).await?;
        let op = db.insert_operation("+", &[a, b]).await?;
        assert_eq!(db.eval(op).await?, Value::Integer(7));
        Ok(())
    }

    #[tokio::test]
    async fn eval_subtraction() -> Result<()> {
        let db = Database::open_in_memory().await?;
        let a = db.insert_literal(10).await?;
        let b = db.insert_literal(3).await?;
        let op = db.insert_operation("-", &[a, b]).await?;
        assert_eq!(db.eval(op).await?, Value::Integer(7));
        Ok(())
    }

    #[tokio::test]
    async fn eval_multiplication() -> Result<()> {
        let db = Database::open_in_memory().await?;
        let a = db.insert_literal(6).await?;
        let b = db.insert_literal(7).await?;
        let op = db.insert_operation("*", &[a, b]).await?;
        assert_eq!(db.eval(op).await?, Value::Integer(42));
        Ok(())
    }

    #[tokio::test]
    async fn eval_division() -> Result<()> {
        let db = Database::open_in_memory().await?;
        let a = db.insert_literal(10).await?;
        let b = db.insert_literal(3).await?;
        let op = db.insert_operation("/", &[a, b]).await?;
        assert_eq!(db.eval(op).await?, Value::Integer(3));
        Ok(())
    }

    #[tokio::test]
    async fn eval_division_by_zero() -> Result<()> {
        let db = Database::open_in_memory().await?;
        let a = db.insert_literal(10).await?;
        let b = db.insert_literal(0).await?;
        let op = db.insert_operation("/", &[a, b]).await?;
        let result = db.eval(op).await;
        assert!(result.is_err());
        Ok(())
    }

    #[tokio::test]
    async fn eval_nested_expression() -> Result<()> {
        // (+ (* 2 3) 1) = 7
        let db = Database::open_in_memory().await?;
        let two = db.insert_literal(2).await?;
        let three = db.insert_literal(3).await?;
        let mul = db.insert_operation("*", &[two, three]).await?;
        let one = db.insert_literal(1).await?;
        let add = db.insert_operation("+", &[mul, one]).await?;
        assert_eq!(db.eval(add).await?, Value::Integer(7));
        Ok(())
    }

    #[tokio::test]
    async fn show_literal() -> Result<()> {
        let db = Database::open_in_memory().await?;
        let id = db.insert_literal(42).await?;
        assert_eq!(db.show(id).await?, "42");
        Ok(())
    }

    #[tokio::test]
    async fn show_operation() -> Result<()> {
        let db = Database::open_in_memory().await?;
        let a = db.insert_literal(1).await?;
        let b = db.insert_literal(2).await?;
        let op = db.insert_operation("+", &[a, b]).await?;
        assert_eq!(db.show(op).await?, "(+ 1 2)");
        Ok(())
    }

    #[tokio::test]
    async fn show_nested() -> Result<()> {
        // (+ (* 2 3) 1)
        let db = Database::open_in_memory().await?;
        let two = db.insert_literal(2).await?;
        let three = db.insert_literal(3).await?;
        let mul = db.insert_operation("*", &[two, three]).await?;
        let one = db.insert_literal(1).await?;
        let add = db.insert_operation("+", &[mul, one]).await?;
        assert_eq!(db.show(add).await?, "(+ (* 2 3) 1)");
        Ok(())
    }

    #[tokio::test]
    async fn show_nonexistent_entity() -> Result<()> {
        let db = Database::open_in_memory().await?;
        let result = db.show(999).await;
        assert!(result.is_err());
        Ok(())
    }

    #[tokio::test]
    async fn eval_entity_with_no_component() -> Result<()> {
        let db = Database::open_in_memory().await?;
        sqlx::query("INSERT INTO entities DEFAULT VALUES")
            .execute(&db.pool)
            .await?;
        let result = db.eval(1).await;
        assert!(matches!(result, Err(Error::NoComponent(1))));
        Ok(())
    }

    #[test]
    fn operator_display() {
        assert_eq!(Operator::Add.to_string(), "+");
        assert_eq!(Operator::Sub.to_string(), "-");
        assert_eq!(Operator::Mul.to_string(), "*");
        assert_eq!(Operator::Div.to_string(), "/");
        assert_eq!(Operator::Eq.to_string(), "==");
        assert_eq!(Operator::Ne.to_string(), "!=");
        assert_eq!(Operator::Lt.to_string(), "<");
        assert_eq!(Operator::Gt.to_string(), ">");
        assert_eq!(Operator::Le.to_string(), "<=");
        assert_eq!(Operator::Ge.to_string(), ">=");
    }

    #[test]
    fn value_display() {
        assert_eq!(Value::Integer(42).to_string(), "42");
        assert_eq!(Value::Boolean(true).to_string(), "true");
        assert_eq!(Value::Boolean(false).to_string(), "false");
    }

    #[test]
    fn value_as_integer_rejects_boolean() {
        let result = Value::Boolean(true).as_integer();
        assert!(matches!(
            result,
            Err(Error::TypeError {
                expected: "integer",
                got: "boolean"
            })
        ));
    }

    #[tokio::test]
    async fn show_entity_with_no_component() -> Result<()> {
        let db = Database::open_in_memory().await?;
        sqlx::query("INSERT INTO entities DEFAULT VALUES")
            .execute(&db.pool)
            .await?;
        let result = db.show(1).await;
        assert!(matches!(result, Err(Error::NoComponent(1))));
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
    async fn eval_bool_true() -> Result<()> {
        let db = Database::open_in_memory().await?;
        let id = db.insert_bool(true).await?;
        assert_eq!(db.eval(id).await?, Value::Boolean(true));
        Ok(())
    }

    #[tokio::test]
    async fn eval_bool_false() -> Result<()> {
        let db = Database::open_in_memory().await?;
        let id = db.insert_bool(false).await?;
        assert_eq!(db.eval(id).await?, Value::Boolean(false));
        Ok(())
    }

    #[tokio::test]
    async fn show_bool_true() -> Result<()> {
        let db = Database::open_in_memory().await?;
        let id = db.insert_bool(true).await?;
        assert_eq!(db.show(id).await?, "true");
        Ok(())
    }

    #[tokio::test]
    async fn show_bool_false() -> Result<()> {
        let db = Database::open_in_memory().await?;
        let id = db.insert_bool(false).await?;
        assert_eq!(db.show(id).await?, "false");
        Ok(())
    }

    #[tokio::test]
    async fn eval_arithmetic_rejects_boolean_operand() -> Result<()> {
        let db = Database::open_in_memory().await?;
        let a = db.insert_literal(1).await?;
        let b = db.insert_bool(true).await?;
        let op = db.insert_operation("+", &[a, b]).await?;
        let result = db.eval(op).await;
        assert!(matches!(
            result,
            Err(Error::TypeError {
                expected: "integer",
                got: "boolean"
            })
        ));
        Ok(())
    }

    #[tokio::test]
    async fn eval_equal_true() -> Result<()> {
        let db = Database::open_in_memory().await?;
        let a = db.insert_literal(5).await?;
        let b = db.insert_literal(5).await?;
        let op = db.insert_operation("==", &[a, b]).await?;
        assert_eq!(db.eval(op).await?, Value::Boolean(true));
        Ok(())
    }

    #[tokio::test]
    async fn eval_equal_false() -> Result<()> {
        let db = Database::open_in_memory().await?;
        let a = db.insert_literal(5).await?;
        let b = db.insert_literal(3).await?;
        let op = db.insert_operation("==", &[a, b]).await?;
        assert_eq!(db.eval(op).await?, Value::Boolean(false));
        Ok(())
    }

    #[tokio::test]
    async fn eval_not_equal() -> Result<()> {
        let db = Database::open_in_memory().await?;
        let a = db.insert_literal(5).await?;
        let b = db.insert_literal(3).await?;
        let op = db.insert_operation("!=", &[a, b]).await?;
        assert_eq!(db.eval(op).await?, Value::Boolean(true));
        Ok(())
    }

    #[tokio::test]
    async fn eval_less_than() -> Result<()> {
        let db = Database::open_in_memory().await?;
        let a = db.insert_literal(3).await?;
        let b = db.insert_literal(5).await?;
        let op = db.insert_operation("<", &[a, b]).await?;
        assert_eq!(db.eval(op).await?, Value::Boolean(true));
        Ok(())
    }

    #[tokio::test]
    async fn eval_greater_than() -> Result<()> {
        let db = Database::open_in_memory().await?;
        let a = db.insert_literal(5).await?;
        let b = db.insert_literal(3).await?;
        let op = db.insert_operation(">", &[a, b]).await?;
        assert_eq!(db.eval(op).await?, Value::Boolean(true));
        Ok(())
    }

    #[tokio::test]
    async fn eval_less_than_or_equal() -> Result<()> {
        let db = Database::open_in_memory().await?;
        let a = db.insert_literal(5).await?;
        let b = db.insert_literal(5).await?;
        let op = db.insert_operation("<=", &[a, b]).await?;
        assert_eq!(db.eval(op).await?, Value::Boolean(true));
        Ok(())
    }

    #[tokio::test]
    async fn eval_greater_than_or_equal() -> Result<()> {
        let db = Database::open_in_memory().await?;
        let a = db.insert_literal(3).await?;
        let b = db.insert_literal(5).await?;
        let op = db.insert_operation(">=", &[a, b]).await?;
        assert_eq!(db.eval(op).await?, Value::Boolean(false));
        Ok(())
    }

    #[tokio::test]
    async fn show_comparison() -> Result<()> {
        let db = Database::open_in_memory().await?;
        let a = db.insert_literal(1).await?;
        let b = db.insert_literal(2).await?;
        let op = db.insert_operation("<", &[a, b]).await?;
        assert_eq!(db.show(op).await?, "(< 1 2)");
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

    #[tokio::test]
    async fn eval_if_true_branch() -> Result<()> {
        let db = Database::open_in_memory().await?;
        let cond = db.insert_bool(true).await?;
        let then_val = db.insert_literal(42).await?;
        let else_val = db.insert_literal(0).await?;
        let if_node = db.insert_if(cond, then_val, else_val).await?;
        assert_eq!(db.eval(if_node).await?, Value::Integer(42));
        Ok(())
    }

    #[tokio::test]
    async fn eval_if_false_branch() -> Result<()> {
        let db = Database::open_in_memory().await?;
        let cond = db.insert_bool(false).await?;
        let then_val = db.insert_literal(42).await?;
        let else_val = db.insert_literal(0).await?;
        let if_node = db.insert_if(cond, then_val, else_val).await?;
        assert_eq!(db.eval(if_node).await?, Value::Integer(0));
        Ok(())
    }

    #[tokio::test]
    async fn eval_if_with_comparison_condition() -> Result<()> {
        // (if (< 3 5) (+ 10 20) 0) => 30
        let db = Database::open_in_memory().await?;
        let three = db.insert_literal(3).await?;
        let five = db.insert_literal(5).await?;
        let cond = db.insert_operation("<", &[three, five]).await?;
        let ten = db.insert_literal(10).await?;
        let twenty = db.insert_literal(20).await?;
        let then_val = db.insert_operation("+", &[ten, twenty]).await?;
        let else_val = db.insert_literal(0).await?;
        let if_node = db.insert_if(cond, then_val, else_val).await?;
        assert_eq!(db.eval(if_node).await?, Value::Integer(30));
        Ok(())
    }

    #[tokio::test]
    async fn eval_if_rejects_integer_condition() -> Result<()> {
        let db = Database::open_in_memory().await?;
        let cond = db.insert_literal(1).await?;
        let then_val = db.insert_literal(42).await?;
        let else_val = db.insert_literal(0).await?;
        let if_node = db.insert_if(cond, then_val, else_val).await?;
        let result = db.eval(if_node).await;
        assert!(matches!(
            result,
            Err(Error::TypeError {
                expected: "boolean",
                got: "integer"
            })
        ));
        Ok(())
    }

    #[tokio::test]
    async fn show_if() -> Result<()> {
        let db = Database::open_in_memory().await?;
        let a = db.insert_literal(1).await?;
        let b = db.insert_literal(2).await?;
        let cond = db.insert_operation("==", &[a, b]).await?;
        let then_val = db.insert_literal(42).await?;
        let else_val = db.insert_literal(0).await?;
        let if_node = db.insert_if(cond, then_val, else_val).await?;
        assert_eq!(db.show(if_node).await?, "(if (== 1 2) 42 0)");
        Ok(())
    }
}
