# Conditionals Implementation Plan

> **For Claude:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** Add boolean values, comparison operators, and if-else branching to Al Lang.

**Architecture:** Introduce a `Value` enum (`Integer`/`Boolean`) so `eval` can return either type. Add `booleans` and `conditionals` component tables to the ECS schema. Extend `Operator` with comparison variants. Type-check at eval time — arithmetic requires integers, comparisons require integers, if-else requires a boolean condition.

**Tech Stack:** Rust, sqlx (async SQLite), tokio, thiserror, clap, cargo-llvm-cov

---

## Important context

- All tests live in `al-lib/src/db.rs` (unit tests) and `al-cli/tests/cli.rs` (integration tests)
- The `Database` struct wraps a `SqlitePool`; all methods are async
- The `Operator` enum has `FromStr`, `Display`, and `as_str` implementations that must stay in sync
- The schema is created in `Database::create_schema()` as a single `raw_sql` call
- The `operations` table has a `CHECK(operator IN (...))` constraint that must be widened
- Run `cargo test --workspace` to run all tests
- Run `cargo fmt --check && cargo clippy --workspace -- -D warnings` for lint checks
- Run `cargo llvm-cov --workspace --html` for coverage
- Use `jj commit -m '...'` to commit (never git)

---

### Task 1: Add `Value` enum and update `eval` return type

**Files:**
- Modify: `al-lib/src/db.rs:1-66` (add `Value` enum, add `TypeError` error variant)
- Modify: `al-lib/src/db.rs:198-263` (change `eval` signature and body)
- Modify: `al-lib/src/db.rs:320-563` (update all tests that call `eval`)
- Modify: `al-cli/src/main.rs:63-65` (update `eval` command to print `Value`)

**Step 1: Add the `Value` enum after the `Operator` impl blocks**

Add this after the `impl fmt::Display for Operator` block (after line 42):

```rust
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
```

**Step 2: Add `TypeError` variant to `Error` enum**

Add after the `DivisionByZero` variant:

```rust
    #[error("type error: expected {expected}, got {got}")]
    TypeError {
        expected: &'static str,
        got: &'static str,
    },
```

**Step 3: Add a helper method on `Value` for extracting integers**

Add an `impl Value` block:

```rust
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
}
```

**Step 4: Change `eval` return type from `Result<i64>` to `Result<Value>`**

Change the signature at line 198 to:

```rust
    pub async fn eval(&self, entity_id: i64) -> Result<Value> {
```

Update the literal return (line 207):
```rust
            return Ok(Value::Integer(value));
```

Update the recursive eval calls to extract integers (the `values` vector, lines 229-233):
```rust
            let mut values = Vec::new();
            for child_id in children {
                let value = Box::pin(self.eval(child_id)).await?.as_integer()?;
                values.push(value);
            }
```

Update the arithmetic match arms (lines 236-247) — they already work with `i64` values, just wrap returns in `Value::Integer`:
```rust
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
            }
```

Update the `NoComponent` path — no change needed, it already returns errors.

**Step 5: Update all existing `eval` tests**

Every test that asserts `db.eval(id).await?` equals an `i64` must now compare against `Value::Integer(n)`. For example:

```rust
    // Before:
    assert_eq!(db.eval(id).await?, 42);
    // After:
    assert_eq!(db.eval(id).await?, Value::Integer(42));
```

Apply this to: `eval_literal`, `eval_addition`, `eval_subtraction`, `eval_multiplication`, `eval_division`, `eval_nested_expression`.

**Step 6: Update CLI `eval` command**

In `al-cli/src/main.rs`, the eval command prints the result. `Value` implements `Display`, so `println!("{}", result)` still works — no code change needed. Just verify.

**Step 7: Write test for `Value::Display`**

```rust
    #[test]
    fn value_display() {
        assert_eq!(Value::Integer(42).to_string(), "42");
        assert_eq!(Value::Boolean(true).to_string(), "true");
        assert_eq!(Value::Boolean(false).to_string(), "false");
    }
```

**Step 8: Write test for `TypeError`**

```rust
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
```

**Step 9: Run tests and checks**

Run: `cargo test --workspace`
Expected: All 27 existing tests pass + 2 new tests pass

Run: `cargo fmt --check && cargo clippy --workspace -- -D warnings`
Expected: Clean

**Step 10: Commit**

```
jj commit -m 'Add Value enum, change eval to return Value instead of i64'
```

---

### Task 2: Add `booleans` table and `insert_bool`

**Files:**
- Modify: `al-lib/src/db.rs` (schema, new method, new tests)

**Step 1: Write failing tests**

```rust
    #[tokio::test]
    async fn schema_includes_booleans_table() -> Result<()> {
        let db = Database::open_in_memory().await?;

        let tables: Vec<String> = sqlx::query_scalar(
            "SELECT name FROM sqlite_master WHERE type='table' AND name != 'sqlite_sequence' ORDER BY name",
        )
        .fetch_all(&db.pool)
        .await?;

        assert_eq!(
            tables,
            vec!["booleans", "children", "entities", "literals", "operations"]
        );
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
```

**Step 2: Run tests to verify they fail**

Run: `cargo test --workspace`
Expected: Compilation errors — `insert_bool` doesn't exist, `booleans` table doesn't exist

**Step 3: Add `booleans` table to schema**

In `create_schema`, add after the `literals` table creation:

```sql
            CREATE TABLE IF NOT EXISTS booleans (
                entity_id INTEGER PRIMARY KEY REFERENCES entities(id),
                value INTEGER NOT NULL CHECK(value IN (0, 1))
            );
```

**Step 4: Implement `insert_bool`**

Add after `insert_literal`:

```rust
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
```

**Step 5: Update the existing `creates_schema` test**

The existing test asserts exactly 4 tables. Update it to expect 5:

```rust
        assert_eq!(
            tables,
            vec!["booleans", "children", "entities", "literals", "operations"]
        );
```

Then remove the new `schema_includes_booleans_table` test since `creates_schema` now covers it.

**Step 6: Run tests and checks**

Run: `cargo test --workspace`
Expected: All tests pass

Run: `cargo fmt --check && cargo clippy --workspace -- -D warnings`
Expected: Clean

**Step 7: Commit**

```
jj commit -m 'Add booleans table and insert_bool'
```

---

### Task 3: Teach `eval` and `show` about booleans

**Files:**
- Modify: `al-lib/src/db.rs` (`eval` and `show` methods, new tests)

**Step 1: Write failing tests**

```rust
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
```

**Step 2: Run tests to verify they fail**

Run: `cargo test --workspace`
Expected: `eval_bool_true` and `eval_bool_false` fail (booleans not handled in `eval`), `show_bool_*` fail similarly, `eval_arithmetic_rejects_boolean_operand` should already pass from Task 1's `as_integer()` call.

**Step 3: Add boolean lookup to `eval`**

In `eval`, after the literal lookup block (after the `if let Some(value) = literal_value` block), add:

```rust
        // Try to fetch boolean value
        let boolean_value: Option<i64> =
            sqlx::query_scalar("SELECT value FROM booleans WHERE entity_id = ?")
                .bind(entity_id)
                .fetch_optional(&self.pool)
                .await?;

        if let Some(value) = boolean_value {
            return Ok(Value::Boolean(value != 0));
        }
```

**Step 4: Add boolean lookup to `show`**

In `show`, after the literal lookup block, add:

```rust
        // Try to fetch boolean value
        let boolean_value: Option<i64> =
            sqlx::query_scalar("SELECT value FROM booleans WHERE entity_id = ?")
                .bind(entity_id)
                .fetch_optional(&self.pool)
                .await?;

        if let Some(value) = boolean_value {
            return Ok(if value != 0 { "true" } else { "false" }.to_string());
        }
```

**Step 5: Run tests and checks**

Run: `cargo test --workspace`
Expected: All tests pass

Run: `cargo fmt --check && cargo clippy --workspace -- -D warnings`
Expected: Clean

**Step 6: Commit**

```
jj commit -m 'Teach eval and show about boolean values'
```

---

### Task 4: Add comparison operators

**Files:**
- Modify: `al-lib/src/db.rs` (`Operator` enum, schema CHECK, eval match arms, new tests)

**Step 1: Write failing tests**

```rust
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
```

**Step 2: Run tests to verify they fail**

Run: `cargo test --workspace`
Expected: Compilation/insertion errors — `"=="` etc. rejected by `Operator::FromStr` and the schema CHECK constraint

**Step 3: Add comparison variants to `Operator`**

```rust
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
```

Update `FromStr`:
```rust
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
```

Update `as_str`:
```rust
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
```

**Step 4: Widen the schema CHECK constraint**

In `create_schema`, update the operations table:

```sql
            CREATE TABLE IF NOT EXISTS operations (
                entity_id INTEGER PRIMARY KEY REFERENCES entities(id),
                operator TEXT NOT NULL CHECK(operator IN ('+', '-', '*', '/', '==', '!=', '<', '>', '<=', '>='))
            );
```

**Step 5: Add an `is_comparison` method to `Operator`**

```rust
impl Operator {
    fn is_comparison(self) -> bool {
        matches!(
            self,
            Self::Eq | Self::Ne | Self::Lt | Self::Gt | Self::Le | Self::Ge
        )
    }
    // ... existing as_str
}
```

**Step 6: Update `eval` to handle comparison operators**

In the eval match block, replace the single match with a check for comparison vs arithmetic:

```rust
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
```

Note: The `unreachable!()` arms exist because the match is split across two blocks. Each block handles a disjoint subset of variants.

**Step 7: Update `operator_display` test**

Add the new operators:

```rust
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
```

**Step 8: Run tests and checks**

Run: `cargo test --workspace`
Expected: All tests pass

Run: `cargo fmt --check && cargo clippy --workspace -- -D warnings`
Expected: Clean. Watch for clippy warnings about the `unreachable!()` arms — if clippy complains, restructure the match.

**Step 9: Commit**

```
jj commit -m 'Add comparison operators (==, !=, <, >, <=, >=)'
```

---

### Task 5: Add `conditionals` table and `insert_if`

**Files:**
- Modify: `al-lib/src/db.rs` (schema, new method, new tests)

**Step 1: Write failing tests**

```rust
    #[tokio::test]
    async fn schema_includes_conditionals_table() -> Result<()> {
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
```

**Step 2: Run tests to verify they fail**

Run: `cargo test --workspace`
Expected: Compilation errors — `insert_if` doesn't exist

**Step 3: Add `conditionals` table to schema**

In `create_schema`, add after the `booleans` table:

```sql
            CREATE TABLE IF NOT EXISTS conditionals (
                entity_id INTEGER PRIMARY KEY REFERENCES entities(id)
            );
```

**Step 4: Update the `creates_schema` test**

Update to expect 6 tables:

```rust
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
```

Then remove the separate `schema_includes_conditionals_table` test.

**Step 5: Implement `insert_if`**

Add after `insert_bool`:

```rust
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
```

**Step 6: Run tests and checks**

Run: `cargo test --workspace`
Expected: All tests pass

Run: `cargo fmt --check && cargo clippy --workspace -- -D warnings`
Expected: Clean

**Step 7: Commit**

```
jj commit -m 'Add conditionals table and insert_if'
```

---

### Task 6: Teach `eval` and `show` about conditionals

**Files:**
- Modify: `al-lib/src/db.rs` (`eval` and `show` methods, new tests)

**Step 1: Write failing tests**

```rust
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
```

**Step 2: Run tests to verify they fail**

Run: `cargo test --workspace`
Expected: Failures — `eval` and `show` don't handle conditionals yet (they fall through to `NoComponent`)

**Step 3: Add `as_boolean` helper to `Value`**

```rust
    fn as_boolean(&self) -> Result<bool> {
        match self {
            Value::Boolean(b) => Ok(*b),
            Value::Integer(_) => Err(Error::TypeError {
                expected: "boolean",
                got: "integer",
            }),
        }
    }
```

**Step 4: Add conditional handling to `eval`**

In `eval`, after the operation block (after the `if let Some(op_str) = operator` block), add a check for conditionals before the entity-exists check:

```rust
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
```

**Step 5: Add conditional handling to `show`**

In `show`, after the operation block, add before the entity-exists check:

```rust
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
```

**Step 6: Run tests and checks**

Run: `cargo test --workspace`
Expected: All tests pass

Run: `cargo fmt --check && cargo clippy --workspace -- -D warnings`
Expected: Clean

**Step 7: Commit**

```
jj commit -m 'Teach eval and show about conditionals'
```

---

### Task 7: Add CLI commands for `insert-bool` and `insert-if`

**Files:**
- Modify: `al-cli/src/main.rs` (new subcommands)
- Modify: `al-cli/tests/cli.rs` (new integration tests)

**Step 1: Write failing integration test**

In `al-cli/tests/cli.rs`:

```rust
#[test]
fn insert_bool_and_eval() {
    let dir = tempfile::tempdir().unwrap();
    let db = dir.path().join("test.db");
    let db_path = db.to_str().unwrap();

    let output = al_with_db(db_path)
        .args(["insert-bool", "true"])
        .output()
        .unwrap();
    assert!(output.status.success());
    let id = String::from_utf8(output.stdout).unwrap().trim().to_string();
    assert_eq!(id, "1");

    let output = al_with_db(db_path).args(["eval", &id]).output().unwrap();
    assert!(output.status.success());
    assert_eq!(String::from_utf8(output.stdout).unwrap().trim(), "true");
}

#[test]
fn insert_if_and_eval() {
    let dir = tempfile::tempdir().unwrap();
    let db = dir.path().join("test.db");
    let db_path = db.to_str().unwrap();

    // Build: (if (< 3 5) 42 0) => 42
    al_with_db(db_path)
        .args(["insert-literal", "3"])
        .output()
        .unwrap();
    al_with_db(db_path)
        .args(["insert-literal", "5"])
        .output()
        .unwrap();
    al_with_db(db_path)
        .args(["insert-operation", "<", "1", "2"])
        .output()
        .unwrap();
    al_with_db(db_path)
        .args(["insert-literal", "42"])
        .output()
        .unwrap();
    al_with_db(db_path)
        .args(["insert-literal", "0"])
        .output()
        .unwrap();
    al_with_db(db_path)
        .args(["insert-if", "3", "4", "5"])
        .output()
        .unwrap();

    let output = al_with_db(db_path).args(["eval", "6"]).output().unwrap();
    assert!(output.status.success());
    assert_eq!(String::from_utf8(output.stdout).unwrap().trim(), "42");

    let output = al_with_db(db_path).args(["show", "6"]).output().unwrap();
    assert!(output.status.success());
    assert_eq!(
        String::from_utf8(output.stdout).unwrap().trim(),
        "(if (< 3 5) 42 0)"
    );
}
```

**Step 2: Run tests to verify they fail**

Run: `cargo test --workspace`
Expected: CLI doesn't recognize `insert-bool` or `insert-if`

**Step 3: Add CLI subcommands**

In `al-cli/src/main.rs`, add to the `Commands` enum:

```rust
    /// Insert a boolean value and return the entity ID
    InsertBool {
        /// The boolean value (true or false)
        value: bool,
    },
    /// Insert an if-else conditional and return the entity ID
    InsertIf {
        /// The condition entity ID
        condition: i64,
        /// The then-branch entity ID
        then_branch: i64,
        /// The else-branch entity ID
        else_branch: i64,
    },
```

Add match arms in `main`:

```rust
        Commands::InsertBool { value } => {
            let id = db.insert_bool(value).await?;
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
```

**Step 4: Run tests and checks**

Run: `cargo test --workspace`
Expected: All tests pass

Run: `cargo fmt --check && cargo clippy --workspace -- -D warnings`
Expected: Clean

**Step 5: Commit**

```
jj commit -m 'Add insert-bool and insert-if CLI commands'
```

---

### Task 8: Coverage check and gap filling

**Files:**
- Modify: `al-lib/src/db.rs` (add tests for any uncovered lines)

**Step 1: Run coverage**

Run: `cargo llvm-cov --workspace --html`

Open `target/llvm-cov/html/index.html` and check for uncovered lines in `db.rs`.

**Step 2: Identify gaps**

Likely candidates for missing coverage:
- `Value::as_boolean` when given a `Boolean` (only tested via the integer-condition error path)
- `NoComponent` errors on entities that have no boolean, literal, operation, or conditional component
- Edge cases in comparison operators (false paths for `!=`, `>`, `<=`, `>=`)

**Step 3: Add tests for any uncovered paths**

Write targeted tests for each uncovered line. For example, if `as_boolean` on a boolean isn't exercised through a direct test:

```rust
    #[test]
    fn value_as_boolean_rejects_integer() {
        let result = Value::Integer(1).as_boolean();
        assert!(matches!(
            result,
            Err(Error::TypeError {
                expected: "boolean",
                got: "integer"
            })
        ));
    }
```

**Step 4: Run coverage again**

Run: `cargo llvm-cov --workspace --html`
Expected: 100% line coverage (0 uncovered lines)

**Step 5: Run full check suite**

Run: `cargo test --workspace && cargo fmt --check && cargo clippy --workspace -- -D warnings`
Expected: All clean

**Step 6: Commit**

```
jj commit -m 'Fill coverage gaps for conditionals'
```
