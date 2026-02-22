# Al Lang MVP Implementation Plan

> **For Claude:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** Build a CLI that creates validated AST nodes in SQLite and evaluates integer arithmetic programs.

**Architecture:** Cargo workspace with `al-lib` (schema, API, interpreter) and `al-cli` (thin binary wrapper). ECS-style SQLite schema where entities are AST nodes and components live in separate tables. All mutations are atomic — the database never holds a partial tree.

**Tech Stack:** Rust, rusqlite, clap, color-eyre, tracing-subscriber, cargo-llvm-cov

---

### Task 1: Scaffold the Cargo workspace

**Files:**
- Create: `Cargo.toml` (workspace root)
- Create: `al-lib/Cargo.toml`
- Create: `al-lib/src/lib.rs`
- Create: `al-cli/Cargo.toml`
- Create: `al-cli/src/main.rs`
- Create: `justfile`

**Step 1: Create workspace root Cargo.toml**

```toml
[workspace]
members = ["al-lib", "al-cli"]
resolver = "2"
```

**Step 2: Create al-lib crate**

```toml
# al-lib/Cargo.toml
[package]
name = "al-lib"
version = "0.1.0"
edition = "2021"

[dependencies]
color-eyre = "0.6"
rusqlite = { version = "0.33", features = ["bundled"] }
tracing = "0.1"

[dev-dependencies]
```

```rust
// al-lib/src/lib.rs
pub fn init() -> color_eyre::Result<()> {
    Ok(())
}
```

**Step 3: Create al-cli crate**

```toml
# al-cli/Cargo.toml
[package]
name = "al-cli"
version = "0.1.0"
edition = "2021"

[[bin]]
name = "al"
path = "src/main.rs"

[dependencies]
al-lib = { path = "../al-lib" }
clap = { version = "4", features = ["derive"] }
color-eyre = "0.6"
tracing-subscriber = "0.3"
```

```rust
// al-cli/src/main.rs
fn main() -> color_eyre::Result<()> {
    color_eyre::install()?;
    tracing_subscriber::fmt::init();
    Ok(())
}
```

**Step 4: Create justfile**

```just
default:
    just --list

build:
    cargo build

test:
    cargo test

coverage:
    cargo llvm-cov --workspace --html
    @echo "Coverage report: target/llvm-cov/html/index.html"
```

**Step 5: Build and verify**

Run: `cargo build`
Expected: compiles without errors

**Step 6: Commit**

Message: `Scaffold Cargo workspace with al-lib and al-cli crates`

---

### Task 2: Schema creation and database initialization

**Files:**
- Modify: `al-lib/src/lib.rs`
- Create: `al-lib/src/db.rs`

**Step 1: Write the failing test**

```rust
// in al-lib/src/db.rs
#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn creates_schema() -> color_eyre::Result<()> {
        let db = Database::open_in_memory()?;

        // Verify all four tables exist by querying sqlite_master
        let tables: Vec<String> = db
            .conn
            .prepare("SELECT name FROM sqlite_master WHERE type='table' ORDER BY name")?
            .query_map([], |row| row.get(0))?
            .collect::<Result<_, _>>()?;

        assert_eq!(tables, vec!["children", "entities", "literals", "operations"]);
        Ok(())
    }
}
```

**Step 2: Run test to verify it fails**

Run: `cargo test -p al-lib`
Expected: FAIL — `Database` not defined

**Step 3: Write minimal implementation**

```rust
// al-lib/src/db.rs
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
            );"
        )?;
        Ok(())
    }
}
```

```rust
// al-lib/src/lib.rs
pub mod db;
```

**Step 4: Run test to verify it passes**

Run: `cargo test -p al-lib`
Expected: PASS

**Step 5: Run coverage**

Run: `just coverage`
Expected: 100% on `db.rs`

**Step 6: Commit**

Message: `Add SQLite schema creation with ECS-style tables`

---

### Task 3: insert_literal

**Files:**
- Modify: `al-lib/src/db.rs`

**Step 1: Write the failing test**

```rust
#[test]
fn insert_literal_returns_entity_id() -> color_eyre::Result<()> {
    let db = Database::open_in_memory()?;
    let id = db.insert_literal(42)?;
    assert_eq!(id, 1);

    let id2 = db.insert_literal(99)?;
    assert_eq!(id2, 2);
    Ok(())
}

#[test]
fn insert_literal_stores_value() -> color_eyre::Result<()> {
    let db = Database::open_in_memory()?;
    let id = db.insert_literal(42)?;

    let value: i64 = db
        .conn
        .query_row("SELECT value FROM literals WHERE entity_id = ?", [id], |row| {
            row.get(0)
        })?;

    assert_eq!(value, 42);
    Ok(())
}
```

**Step 2: Run test to verify it fails**

Run: `cargo test -p al-lib`
Expected: FAIL — `insert_literal` not defined

**Step 3: Write minimal implementation**

```rust
// Add to Database impl in al-lib/src/db.rs

pub fn insert_literal(&self, value: i64) -> Result<i64> {
    let tx = self.conn.unchecked_transaction()?;
    tx.execute("INSERT INTO entities DEFAULT VALUES", [])?;
    let entity_id = tx.last_insert_rowid();
    tx.execute(
        "INSERT INTO literals (entity_id, value) VALUES (?, ?)",
        rusqlite::params![entity_id, value],
    )?;
    tx.commit()?;
    Ok(entity_id)
}
```

**Step 4: Run test to verify it passes**

Run: `cargo test -p al-lib`
Expected: PASS

**Step 5: Run coverage**

Run: `just coverage`
Expected: 100%

**Step 6: Commit**

Message: `Add insert_literal to create literal entities atomically`

---

### Task 4: insert_operation

**Files:**
- Modify: `al-lib/src/db.rs`

**Step 1: Write the failing tests**

```rust
#[test]
fn insert_operation_with_two_literals() -> color_eyre::Result<()> {
    let db = Database::open_in_memory()?;
    let a = db.insert_literal(1)?;
    let b = db.insert_literal(2)?;
    let op = db.insert_operation("+", &[a, b])?;
    assert_eq!(op, 3);
    Ok(())
}

#[test]
fn insert_operation_rejects_wrong_arity() -> color_eyre::Result<()> {
    let db = Database::open_in_memory()?;
    let a = db.insert_literal(1)?;
    let result = db.insert_operation("+", &[a]);
    assert!(result.is_err());
    Ok(())
}

#[test]
fn insert_operation_rejects_three_operands() -> color_eyre::Result<()> {
    let db = Database::open_in_memory()?;
    let a = db.insert_literal(1)?;
    let b = db.insert_literal(2)?;
    let c = db.insert_literal(3)?;
    let result = db.insert_operation("+", &[a, b, c]);
    assert!(result.is_err());
    Ok(())
}

#[test]
fn insert_operation_rejects_nonexistent_child() -> color_eyre::Result<()> {
    let db = Database::open_in_memory()?;
    let a = db.insert_literal(1)?;
    let result = db.insert_operation("+", &[a, 999]);
    assert!(result.is_err());
    Ok(())
}

#[test]
fn insert_operation_rejects_invalid_operator() -> color_eyre::Result<()> {
    let db = Database::open_in_memory()?;
    let a = db.insert_literal(1)?;
    let b = db.insert_literal(2)?;
    let result = db.insert_operation("%", &[a, b]);
    assert!(result.is_err());
    Ok(())
}
```

**Step 2: Run test to verify they fail**

Run: `cargo test -p al-lib`
Expected: FAIL — `insert_operation` not defined

**Step 3: Write minimal implementation**

```rust
// Add to Database impl in al-lib/src/db.rs

pub fn insert_operation(&self, operator: &str, children: &[i64]) -> Result<i64> {
    // Validate operator
    if !matches!(operator, "+" | "-" | "*" | "/") {
        color_eyre::eyre::bail!("invalid operator: {operator}");
    }

    // Validate arity (all MVP operators require exactly 2 operands)
    if children.len() != 2 {
        color_eyre::eyre::bail!(
            "operator '{operator}' requires 2 operands, got {}",
            children.len()
        );
    }

    let tx = self.conn.unchecked_transaction()?;

    // Validate all children exist
    for &child_id in children {
        let exists: bool = tx.query_row(
            "SELECT EXISTS(SELECT 1 FROM entities WHERE id = ?)",
            [child_id],
            |row| row.get(0),
        )?;
        if !exists {
            color_eyre::eyre::bail!("child entity {child_id} does not exist");
        }
    }

    tx.execute("INSERT INTO entities DEFAULT VALUES", [])?;
    let entity_id = tx.last_insert_rowid();
    tx.execute(
        "INSERT INTO operations (entity_id, operator) VALUES (?, ?)",
        rusqlite::params![entity_id, operator],
    )?;
    for (position, &child_id) in children.iter().enumerate() {
        tx.execute(
            "INSERT INTO children (parent_id, child_id, position) VALUES (?, ?, ?)",
            rusqlite::params![entity_id, child_id, position as i64],
        )?;
    }
    tx.commit()?;
    Ok(entity_id)
}
```

**Step 4: Run test to verify they pass**

Run: `cargo test -p al-lib`
Expected: PASS

**Step 5: Run coverage**

Run: `just coverage`
Expected: 100%

**Step 6: Commit**

Message: `Add insert_operation with arity and existence validation`

---

### Task 5: eval — literals

**Files:**
- Modify: `al-lib/src/db.rs`

**Step 1: Write the failing test**

```rust
#[test]
fn eval_literal() -> color_eyre::Result<()> {
    let db = Database::open_in_memory()?;
    let id = db.insert_literal(42)?;
    assert_eq!(db.eval(id)?, 42);
    Ok(())
}

#[test]
fn eval_nonexistent_entity() -> color_eyre::Result<()> {
    let db = Database::open_in_memory()?;
    let result = db.eval(999);
    assert!(result.is_err());
    Ok(())
}
```

**Step 2: Run test to verify it fails**

Run: `cargo test -p al-lib`
Expected: FAIL — `eval` not defined

**Step 3: Write minimal implementation**

```rust
// Add to Database impl in al-lib/src/db.rs

pub fn eval(&self, entity_id: i64) -> Result<i64> {
    // Check if it's a literal
    let literal: Option<i64> = self
        .conn
        .query_row(
            "SELECT value FROM literals WHERE entity_id = ?",
            [entity_id],
            |row| row.get(0),
        )
        .optional()?;

    if let Some(value) = literal {
        return Ok(value);
    }

    // Check if entity exists at all
    let exists: bool = self.conn.query_row(
        "SELECT EXISTS(SELECT 1 FROM entities WHERE id = ?)",
        [entity_id],
        |row| row.get(0),
    )?;

    if !exists {
        color_eyre::eyre::bail!("entity {entity_id} does not exist");
    }

    color_eyre::eyre::bail!("entity {entity_id} has no component (neither literal nor operation)");
}
```

Note: add `use rusqlite::OptionalExtension;` at the top of `db.rs` for the `.optional()` method.

**Step 4: Run test to verify it passes**

Run: `cargo test -p al-lib`
Expected: PASS

**Step 5: Commit**

Message: `Add eval for literal entities`

---

### Task 6: eval — operations

**Files:**
- Modify: `al-lib/src/db.rs`

**Step 1: Write the failing tests**

```rust
#[test]
fn eval_addition() -> color_eyre::Result<()> {
    let db = Database::open_in_memory()?;
    let a = db.insert_literal(3)?;
    let b = db.insert_literal(4)?;
    let op = db.insert_operation("+", &[a, b])?;
    assert_eq!(db.eval(op)?, 7);
    Ok(())
}

#[test]
fn eval_subtraction() -> color_eyre::Result<()> {
    let db = Database::open_in_memory()?;
    let a = db.insert_literal(10)?;
    let b = db.insert_literal(3)?;
    let op = db.insert_operation("-", &[a, b])?;
    assert_eq!(db.eval(op)?, 7);
    Ok(())
}

#[test]
fn eval_multiplication() -> color_eyre::Result<()> {
    let db = Database::open_in_memory()?;
    let a = db.insert_literal(6)?;
    let b = db.insert_literal(7)?;
    let op = db.insert_operation("*", &[a, b])?;
    assert_eq!(db.eval(op)?, 42);
    Ok(())
}

#[test]
fn eval_division() -> color_eyre::Result<()> {
    let db = Database::open_in_memory()?;
    let a = db.insert_literal(10)?;
    let b = db.insert_literal(3)?;
    let op = db.insert_operation("/", &[a, b])?;
    assert_eq!(db.eval(op)?, 3);
    Ok(())
}

#[test]
fn eval_division_by_zero() -> color_eyre::Result<()> {
    let db = Database::open_in_memory()?;
    let a = db.insert_literal(10)?;
    let b = db.insert_literal(0)?;
    let op = db.insert_operation("/", &[a, b])?;
    let result = db.eval(op);
    assert!(result.is_err());
    Ok(())
}

#[test]
fn eval_nested_expression() -> color_eyre::Result<()> {
    // (+ (* 2 3) 1) = 7
    let db = Database::open_in_memory()?;
    let two = db.insert_literal(2)?;
    let three = db.insert_literal(3)?;
    let mul = db.insert_operation("*", &[two, three])?;
    let one = db.insert_literal(1)?;
    let add = db.insert_operation("+", &[mul, one])?;
    assert_eq!(db.eval(add)?, 7);
    Ok(())
}
```

**Step 2: Run test to verify they fail**

Run: `cargo test -p al-lib`
Expected: FAIL — the existing `eval` only handles literals

**Step 3: Extend eval to handle operations**

Replace the bail at the end of `eval` with operation handling:

```rust
// After the literal check, replace the entity-existence check and final bail with:

// Check if it's an operation
let operation: Option<String> = self
    .conn
    .query_row(
        "SELECT operator FROM operations WHERE entity_id = ?",
        [entity_id],
        |row| row.get(0),
    )
    .optional()?;

if let Some(operator) = operation {
    // Get children ordered by position
    let mut stmt = self.conn.prepare(
        "SELECT child_id FROM children WHERE parent_id = ? ORDER BY position"
    )?;
    let child_ids: Vec<i64> = stmt
        .query_map([entity_id], |row| row.get(0))?
        .collect::<Result<_, _>>()?;

    let left = self.eval(child_ids[0])?;
    let right = self.eval(child_ids[1])?;

    return match operator.as_str() {
        "+" => Ok(left + right),
        "-" => Ok(left - right),
        "*" => Ok(left * right),
        "/" => {
            if right == 0 {
                color_eyre::eyre::bail!("division by zero");
            }
            Ok(left / right)
        }
        _ => color_eyre::eyre::bail!("unknown operator: {operator}"),
    };
}

// Entity exists but has no component
let exists: bool = self.conn.query_row(
    "SELECT EXISTS(SELECT 1 FROM entities WHERE id = ?)",
    [entity_id],
    |row| row.get(0),
)?;

if !exists {
    color_eyre::eyre::bail!("entity {entity_id} does not exist");
}

color_eyre::eyre::bail!("entity {entity_id} has no component (neither literal nor operation)");
```

**Step 4: Run test to verify they pass**

Run: `cargo test -p al-lib`
Expected: PASS

**Step 5: Run coverage**

Run: `just coverage`
Expected: 100%

**Step 6: Commit**

Message: `Add eval for operations with recursive tree walking`

---

### Task 7: show

**Files:**
- Modify: `al-lib/src/db.rs`

**Step 1: Write the failing tests**

```rust
#[test]
fn show_literal() -> color_eyre::Result<()> {
    let db = Database::open_in_memory()?;
    let id = db.insert_literal(42)?;
    assert_eq!(db.show(id)?, "42");
    Ok(())
}

#[test]
fn show_operation() -> color_eyre::Result<()> {
    let db = Database::open_in_memory()?;
    let a = db.insert_literal(1)?;
    let b = db.insert_literal(2)?;
    let op = db.insert_operation("+", &[a, b])?;
    assert_eq!(db.show(op)?, "(+ 1 2)");
    Ok(())
}

#[test]
fn show_nested() -> color_eyre::Result<()> {
    // (+ (* 2 3) 1)
    let db = Database::open_in_memory()?;
    let two = db.insert_literal(2)?;
    let three = db.insert_literal(3)?;
    let mul = db.insert_operation("*", &[two, three])?;
    let one = db.insert_literal(1)?;
    let add = db.insert_operation("+", &[mul, one])?;
    assert_eq!(db.show(add)?, "(+ (* 2 3) 1)");
    Ok(())
}

#[test]
fn show_nonexistent_entity() -> color_eyre::Result<()> {
    let db = Database::open_in_memory()?;
    let result = db.show(999);
    assert!(result.is_err());
    Ok(())
}
```

**Step 2: Run test to verify they fail**

Run: `cargo test -p al-lib`
Expected: FAIL — `show` not defined

**Step 3: Write minimal implementation**

```rust
// Add to Database impl in al-lib/src/db.rs

pub fn show(&self, entity_id: i64) -> Result<String> {
    // Check if it's a literal
    let literal: Option<i64> = self
        .conn
        .query_row(
            "SELECT value FROM literals WHERE entity_id = ?",
            [entity_id],
            |row| row.get(0),
        )
        .optional()?;

    if let Some(value) = literal {
        return Ok(value.to_string());
    }

    // Check if it's an operation
    let operation: Option<String> = self
        .conn
        .query_row(
            "SELECT operator FROM operations WHERE entity_id = ?",
            [entity_id],
            |row| row.get(0),
        )
        .optional()?;

    if let Some(operator) = operation {
        let mut stmt = self.conn.prepare(
            "SELECT child_id FROM children WHERE parent_id = ? ORDER BY position"
        )?;
        let child_ids: Vec<i64> = stmt
            .query_map([entity_id], |row| row.get(0))?
            .collect::<Result<_, _>>()?;

        let child_strs: Vec<String> = child_ids
            .iter()
            .map(|&id| self.show(id))
            .collect::<Result<_, _>>()?;

        return Ok(format!("({} {})", operator, child_strs.join(" ")));
    }

    let exists: bool = self.conn.query_row(
        "SELECT EXISTS(SELECT 1 FROM entities WHERE id = ?)",
        [entity_id],
        |row| row.get(0),
    )?;

    if !exists {
        color_eyre::eyre::bail!("entity {entity_id} does not exist");
    }

    color_eyre::eyre::bail!("entity {entity_id} has no component");
}
```

**Step 4: Run test to verify they pass**

Run: `cargo test -p al-lib`
Expected: PASS

**Step 5: Run coverage**

Run: `just coverage`
Expected: 100%

**Step 6: Commit**

Message: `Add show for read-only textual representation of AST`

---

### Task 8: CLI commands

**Files:**
- Modify: `al-cli/src/main.rs`

**Step 1: Write the failing integration test**

```rust
// al-cli/tests/cli.rs
use std::process::Command;

fn al() -> Command {
    Command::new(env!("CARGO_BIN_EXE_al"))
}

fn al_with_db(db_path: &str) -> Command {
    let mut cmd = al();
    cmd.args(["--db", db_path]);
    cmd
}

#[test]
fn insert_literal_and_eval() {
    let dir = tempfile::tempdir().unwrap();
    let db = dir.path().join("test.db");
    let db_path = db.to_str().unwrap();

    let output = al_with_db(db_path)
        .args(["insert-literal", "42"])
        .output()
        .unwrap();
    assert!(output.status.success());
    let id = String::from_utf8(output.stdout).unwrap().trim().to_string();
    assert_eq!(id, "1");

    let output = al_with_db(db_path)
        .args(["eval", &id])
        .output()
        .unwrap();
    assert!(output.status.success());
    assert_eq!(String::from_utf8(output.stdout).unwrap().trim(), "42");
}

#[test]
fn insert_operation_and_eval() {
    let dir = tempfile::tempdir().unwrap();
    let db = dir.path().join("test.db");
    let db_path = db.to_str().unwrap();

    al_with_db(db_path).args(["insert-literal", "3"]).output().unwrap();
    al_with_db(db_path).args(["insert-literal", "4"]).output().unwrap();

    let output = al_with_db(db_path)
        .args(["insert-operation", "+", "1", "2"])
        .output()
        .unwrap();
    assert!(output.status.success());

    let output = al_with_db(db_path)
        .args(["eval", "3"])
        .output()
        .unwrap();
    assert!(output.status.success());
    assert_eq!(String::from_utf8(output.stdout).unwrap().trim(), "7");
}

#[test]
fn show_nested_expression() {
    let dir = tempfile::tempdir().unwrap();
    let db = dir.path().join("test.db");
    let db_path = db.to_str().unwrap();

    al_with_db(db_path).args(["insert-literal", "2"]).output().unwrap();
    al_with_db(db_path).args(["insert-literal", "3"]).output().unwrap();
    al_with_db(db_path).args(["insert-operation", "*", "1", "2"]).output().unwrap();
    al_with_db(db_path).args(["insert-literal", "1"]).output().unwrap();
    al_with_db(db_path).args(["insert-operation", "+", "3", "4"]).output().unwrap();

    let output = al_with_db(db_path)
        .args(["show", "5"])
        .output()
        .unwrap();
    assert!(output.status.success());
    assert_eq!(String::from_utf8(output.stdout).unwrap().trim(), "(+ (* 2 3) 1)");
}

#[test]
fn insert_operation_wrong_arity_fails() {
    let dir = tempfile::tempdir().unwrap();
    let db = dir.path().join("test.db");
    let db_path = db.to_str().unwrap();

    al_with_db(db_path).args(["insert-literal", "1"]).output().unwrap();

    let output = al_with_db(db_path)
        .args(["insert-operation", "+", "1"])
        .output()
        .unwrap();
    assert!(!output.status.success());
}
```

**Step 2: Run test to verify it fails**

Run: `cargo test -p al-cli`
Expected: FAIL — CLI has no commands

**Step 3: Write minimal implementation**

Add `tempfile` to `al-cli/Cargo.toml` dev-dependencies:

```toml
[dev-dependencies]
tempfile = "3"
```

```rust
// al-cli/src/main.rs
use clap::{Parser, Subcommand};
use color_eyre::Result;

#[derive(Parser)]
#[command(name = "al")]
struct Cli {
    #[arg(long, default_value = "al.db")]
    db: String,

    #[command(subcommand)]
    command: Commands,
}

#[derive(Subcommand)]
enum Commands {
    InsertLiteral { value: i64 },
    InsertOperation { operator: String, children: Vec<i64> },
    Eval { entity_id: i64 },
    Show { entity_id: i64 },
}

fn main() -> Result<()> {
    color_eyre::install()?;
    tracing_subscriber::fmt::init();

    let cli = Cli::parse();
    let db = al_lib::db::Database::open(&cli.db)?;

    match cli.command {
        Commands::InsertLiteral { value } => {
            let id = db.insert_literal(value)?;
            println!("{id}");
        }
        Commands::InsertOperation { operator, children } => {
            let id = db.insert_operation(&operator, &children)?;
            println!("{id}");
        }
        Commands::Eval { entity_id } => {
            let result = db.eval(entity_id)?;
            println!("{result}");
        }
        Commands::Show { entity_id } => {
            let text = db.show(entity_id)?;
            println!("{text}");
        }
    }

    Ok(())
}
```

**Step 4: Run test to verify they pass**

Run: `cargo test -p al-cli`
Expected: PASS

**Step 5: Run full test suite and coverage**

Run: `cargo test --workspace && just coverage`
Expected: all tests pass, 100% coverage

**Step 6: Commit**

Message: `Add CLI with insert-literal, insert-operation, eval, and show commands`

---

### Task 9: Final verification

**Step 1: Run the full example from the design doc**

```sh
al --db /tmp/al-test.db insert-literal 2
al --db /tmp/al-test.db insert-literal 3
al --db /tmp/al-test.db insert-operation '*' 1 2
al --db /tmp/al-test.db insert-literal 1
al --db /tmp/al-test.db insert-operation '+' 3 4
al --db /tmp/al-test.db eval 5
al --db /tmp/al-test.db show 5
```

Expected output: `7` and `(+ (* 2 3) 1)`

**Step 2: Run coverage and verify 100%**

Run: `just coverage`
Expected: 100% line coverage

**Step 3: Commit if any cleanup was needed**

Message: whatever fits the changes
