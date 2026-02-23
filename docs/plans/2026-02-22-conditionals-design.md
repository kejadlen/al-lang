# Conditionals Design

## Goal

Add boolean values, comparison operators, and if-else branching to Al Lang.
After this, programs can make decisions — the first step toward fibonacci.

## Values

`eval` currently returns `i64`. With booleans it returns a `Value` enum:

```rust
enum Value {
    Integer(i64),
    Boolean(bool),
}
```

Arithmetic operators require integer operands and return integers. Comparison
operators require integer operands and return booleans. If-else requires a
boolean condition and returns whatever the chosen branch returns.

## Schema changes

### `booleans` (new table)

| Column    | Type    | Constraints                         |
|-----------|---------|-------------------------------------|
| entity_id | INTEGER | PRIMARY KEY, FOREIGN KEY → entities |
| value     | INTEGER | NOT NULL, CHECK(value IN (0, 1))    |

SQLite has no native boolean type. 0 is false, 1 is true.

### `conditionals` (new table)

| Column    | Type    | Constraints                         |
|-----------|---------|-------------------------------------|
| entity_id | INTEGER | PRIMARY KEY, FOREIGN KEY → entities |

Marks an entity as an if-else node. Its three children live in the existing
`children` table at positions 0 (condition), 1 (then-branch), and
2 (else-branch).

### `operations` (modified)

The operator CHECK constraint expands to include comparison operators:
`==`, `!=`, `<`, `>`, `<=`, `>=`.

## API (al-lib)

### `insert_bool(value: bool) -> Result<i64>`

Creates an entity and its boolean component. Returns the entity ID.

### `insert_if(condition: i64, then_branch: i64, else_branch: i64) -> Result<i64>`

Validates that all three child IDs exist. Creates the entity, its conditional
component, and three child relationships (positions 0, 1, 2) in one
transaction. Returns the entity ID.

### `eval(entity_id: i64) -> Result<Value>`

Extended behavior:

- Literal integer: returns `Value::Integer`.
- Boolean: returns `Value::Boolean`.
- Arithmetic operation: requires integer children, returns `Value::Integer`.
- Comparison operation: requires integer children, returns `Value::Boolean`.
- Conditional: evaluates position 0. If `true`, evaluates and returns position
  1. If `false`, evaluates and returns position 2. Only the chosen branch is
  evaluated. Returns a type error if the condition is not a boolean.

### `show(entity_id: i64) -> Result<String>`

- Boolean: `true` or `false`.
- Conditional: `(if condition then else)`.

## Error handling

A new `TypeError` variant covers type mismatches:

- Arithmetic on booleans.
- Comparison on booleans (for now — cross-type comparison is a future concern).
- Non-boolean condition in if-else.

## CLI

Two new commands:

- `al insert-bool <true|false>` — prints the new entity ID.
- `al insert-if <condition-id> <then-id> <else-id>` — prints the new entity ID.

## Example programs

`(if (== 1 1) 42 0)` → `42`

`(if (< 3 5) (+ 10 20) 0)` → `30`

## What this enables next

With conditionals and comparisons, the remaining constructs for fibonacci are
let-bindings (or variables) and named functions with recursion.
