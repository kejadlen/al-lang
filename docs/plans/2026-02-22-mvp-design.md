# Al Lang MVP Design

## Goal

Build the smallest thing that tests the core idea: LLMs construct programs by
inserting validated AST nodes into a SQLite database, and those programs run.

The MVP handles integer arithmetic — four operators, no variables, no functions.
Each new language feature will add programs to a growing test suite. All previous
programs must keep passing.

## Design criteria

- The AST in the database must never be in a partial state. Every write produces
  a valid, complete tree.
- No syntactic errors are possible. The API rejects malformed input before it
  reaches the database.
- 100% code coverage.

## Project structure

A Cargo workspace with two crates:

- `al-lib` — owns the SQLite schema, AST manipulation API, and tree-walking
  interpreter
- `al-cli` — binary crate providing the CLI; a thin wrapper over `al-lib`

A `justfile` at the workspace root for build, test, and coverage tasks.

Dependencies:

- `rusqlite` for SQLite
- `clap` for CLI argument parsing
- `color-eyre` for error handling
- `tracing-subscriber` for logging
- `cargo-llvm-cov` for coverage

## SQLite schema (ECS-style)

Entities are AST nodes. Components live in separate tables.

### `entities`

| Column | Type    | Constraints                  |
|--------|---------|------------------------------|
| id     | INTEGER | PRIMARY KEY AUTOINCREMENT    |

### `literals`

| Column    | Type    | Constraints                          |
|-----------|---------|--------------------------------------|
| entity_id | INTEGER | PRIMARY KEY, FOREIGN KEY → entities  |
| value     | INTEGER | NOT NULL                             |

### `operations`

| Column    | Type    | Constraints                          |
|-----------|---------|--------------------------------------|
| entity_id | INTEGER | PRIMARY KEY, FOREIGN KEY → entities  |
| operator  | TEXT    | NOT NULL, CHECK(operator IN ('+', '-', '*', '/')) |

### `children`

| Column    | Type    | Constraints                                     |
|-----------|---------|--------------------------------------------------|
| parent_id | INTEGER | NOT NULL, FOREIGN KEY → entities                 |
| child_id  | INTEGER | NOT NULL, FOREIGN KEY → entities                 |
| position  | INTEGER | NOT NULL                                         |
|           |         | UNIQUE(parent_id, position)                      |

## API (al-lib)

The library exposes two insertion functions and two query functions. Both
insertion functions validate completeness and write all rows in a single
transaction. If validation fails, nothing is written.

### `insert_literal(value: i64) -> Result<EntityId>`

Creates an entity and its literal component. Returns the entity ID.

### `insert_operation(operator: Op, children: &[EntityId]) -> Result<EntityId>`

Validates that the operator's arity matches the number of children and that all
child IDs exist in the database. Creates the entity, its operation component, and
all child relationships in one transaction. Returns the entity ID.

Arity for the MVP: all four operators require exactly 2 operands.

### `eval(entity_id: EntityId) -> Result<i64>`

Recursively evaluates the subtree rooted at the given entity. Literals return
their value. Operations evaluate children left-to-right and apply the operator.
Division by zero returns an error.

### `show(entity_id: EntityId) -> Result<String>`

Returns a read-only textual representation of the subtree — e.g., `(+ 1 2)`.

## CLI (al-cli)

Each command maps to one library call. The database file defaults to `al.db` in
the current directory; `--db <path>` overrides it.

- `al insert-literal <value>` — prints the new entity ID
- `al insert-operation <operator> <child-id>...` — prints the new entity ID
- `al eval <entity-id>` — prints the integer result
- `al show <entity-id>` — prints the textual representation

## Tree-walking interpreter

The interpreter lives in `al-lib`. It takes an entity ID, loads the subtree from
SQLite, and evaluates recursively:

1. Look up the entity. Determine whether it is a literal or operation.
2. Literal: return its value.
3. Operation: evaluate each child by position order, then apply the operator.

Errors: division by zero, unknown entity ID, entity with no component (neither
literal nor operation).

## Testing strategy

Tests live primarily in `al-lib` since the CLI is a thin wrapper.

- Each test creates an in-memory SQLite database, inserts a complete program,
  and asserts on the evaluation result or textual representation.
- Error cases tested explicitly: division by zero, wrong arity, nonexistent
  entity, duplicate position, entity that is both literal and operation.
- Integration tests in `al-cli` invoke the binary and check stdout/stderr.
- Coverage tracked via `cargo-llvm-cov`, enforced in the justfile.

## Example: evaluating `(+ (* 2 3) 1)`

```
$ al insert-literal 2
1
$ al insert-literal 3
2
$ al insert-operation '*' 1 2
3
$ al insert-literal 1
4
$ al insert-operation '+' 3 4
5
$ al eval 5
7
$ al show 5
(+ (* 2 3) 1)
```

## Open questions (deferred beyond MVP)

- Content hashing strategy (Merkle tree over AST nodes)
- LLM-facing API (tool calls vs. CLI invocation)
- Additional types (floats, strings, booleans, nil)
- Named functions and variables
- Web-based visualization
- Static type system
- Self-hosting
