# Phase B design: Al owns the store

## Goal

Take Rust out of Al. The [checker](2026-12-20-checker-design.md) and the
[export and outline](2026-12-20-export-outline-design.md) steps moved the
tree logic into Al programs while Rust kept the store. This phase moves the
store and the `al` command into Al too, one command at a time, until no
Rust is left: no Cargo workspace and no Rust toolchain in the flake.

## Facts

- nixpkgs packages `lsqlite3` 0.9.7 for Lua 5.4, which the flake now gives
  `lua` and `fennel` through `lua5_4.withPackages`.
- Loading the seed and the four other compiled programs under `fennel`
  takes about 40 ms, so an Al `al` needs no precompiled Lua.
- Lua recurses 100,000 levels deep in plain Lua calls. The 64-node limit on
  trees comes only from handing them to Fennel as source text, so it goes
  away once Al builds the tables from SQLite rows.

## Capabilities

1. An Al store program opens a database, creating the schema if it has no
   tables, and gives `load`, `parents`, `chains`, the inserts, and the
   edits, in the schema Rust uses today. The schema stays the same so that
   Rust and Al can share a database file during the migration.
2. An Al CLI program, run by a `bin/al` launcher, is the `al` command. It
   runs the other programs by `require`.
3. The insert commands check a new node with the checker, so the rules live
   in one place, and Rust's copy of them goes away.
4. `al import` reads a file with `fennel.parser`, which reads without
   evaluating, so the Rust reader goes away.
5. At the end, the tests run against the Al `al`, and there is no Rust.

## Decisions

- Effects. The store and the CLI do I/O and call SQLite, through Lua's
  library and `require` by name, as any Al program can. The compiler, the
  show program, the checker, the export program, and the outline program
  stay pure functions of a tree.
- Programs use each other by `require`: Fennel finds a compiled program
  such as `check.fnl` on its path, and the module's value is the program's
  value. Al gains no module feature. The shared helpers can later become
  one module that the others require, replacing their copies; the compiler
  stays self-contained, since the seed must load on its own.
- The Al CLI is `al` from the first step. A command it doesn't handle yet
  goes to the Rust binary, renamed `al-rust`, with the same arguments,
  stdin, stdout, and exit code, so Rust shrinks command by command.
- Tests. The CLI-level tests in `al-cli/tests` stay in Rust and run the Al
  `al` until the last step. Tests of Rust code that moves to Al move to
  plain Fennel files with a small runner, not to a test library and not to
  stored Al programs.

A broken compiled program can break the `al` commands that would fix it,
since `al` is itself Al. Restore the generated files from git (`jj restore`
or `git checkout`) to recover; `bootstrap.sh` compiles with `fennel`
directly, so `just reseed` still works on a fixed source.

## Steps

| Step | Moves to Al | Leaves Rust |
|---|---|---|
| B1 | `lsqlite3`; the store's read side; the CLI, the launcher, and the read commands: `export`, `tree`, `path`, `parents`, `compile`, `show` | those commands |
| B2 | `import` and the `insert-*` commands, with a checker mode for one node | `import.rs`, the checks in `db.rs`, `symbol.rs`, `operator.rs` |
| B3 | The edit commands | `edit.rs` |
| B4 | The remaining tests, then the Cargo workspace and the Rust toolchain | everything left, `load.rs` and al-bootstrap's wrappers included |

Each step gets its own contracts when it starts; B1's are below.

## B1 contracts

### Components

- `al-bootstrap/programs/store.al.fnl`, the store, compiled to
  `al-bootstrap/store.fnl`.
- `al-bootstrap/programs/cli.al.fnl`, the CLI, compiled to
  `al-bootstrap/cli.fnl`.
- `al-bootstrap/run-cli.fnl`, glue like `driver.fnl`: it calls the CLI with
  the command line and exits with the code the CLI returns.
- `bin/al`, a shell launcher: it puts `al-bootstrap/?.fnl` on Fennel's path
  and runs `run-cli.fnl` with its arguments. `AL_RUST` names the Rust
  binary, `target/debug/al-rust` by default.

### The store

Its value is a table of functions over an `lsqlite3` connection:

```fennel
(store.open path)          ; a store: connects, turns on foreign keys, and
                           ; creates the tables when the file has none
(store.load s id)          ; a loaded tree, as Database::load gives it but
                           ; as a table, with no depth limit
(store.parents s id)       ; [[parent position] ...], as `al parents` prints
(store.chains s id)        ; {:chains ... :more ... :limit 20}, as a table
```

A missing entity, an entity with no component, and a malformed node raise
errors with the messages `db.rs` gives (`entity 99 not found` and the
rest), which `al` prints as Rust does.

### The CLI

Its value is a function of the command line (a sequence of strings) that
returns an exit code. It reads `--db FILE` and the command, opens the
store, runs the command, and prints what Rust prints, ending in a newline:

- `export ID`: the export program on `load`.
- `tree ID [--depth N]` and `path ID`: the outline program.
- `parents ID`: one `PARENT POSITION` line per parent.
- `compile ID` and `show ID`: the seed and the show program on `load`.

An error prints `error: MESSAGE` to stderr and returns 1. Any other command,
and `--help`, go to `al-rust` with the same arguments.

### Tests

The `al-cli/tests` run `bin/al`, with `AL_RUST` set to Cargo's `al-rust`,
so they test the Al CLI and the Al store. `al-bootstrap/tests/fennel` holds
Fennel tests with a small runner, which `al-bootstrap/tests/fennel.rs` runs
under `cargo test`; `store.fnl` there checks the store's errors and a tree
500 deep.

`load.rs` and al-bootstrap's Rust wrappers (`compile`, `show`, `export`,
`outline`) stay until B4, as the harness for the program tests in
`al-bootstrap/tests`, which build trees in in-memory databases through
`al-lib`, which the Al store can't open. The CLI no longer uses them. B4
ports those tests to Fennel and deletes both. (Recorded at B1: the plan was
to delete `load.rs` then.)

### Found at B1

The checker accepts `(set (. (. t i) k) v)`, but Fennel refuses it: in a
`set` of a `.`, the table must be a symbol. The checker should refuse it.

## B2 contracts

### Scope, as found at B2

B2 can't delete all that the steps table says. `edit.rs` stays until B3 and
uses `symbol.rs`, `operator.rs`, `distinct_bindings`, and
`check_set_target`; the program tests in `al-bootstrap/tests` build their
trees with al-lib's `import`, as they use `load.rs`. So B2 moves the
commands and the rules, and the Rust goes later:

- `al import` and every `insert-*` command run in Al. Their Rust arms
  become `moved_to_al`, kept for `--help` and argument errors as in B1.
- The checks in `db.rs` that `edit.rs` doesn't share go, with their tests,
  so its `insert_*` functions only write rows, for the test harness.
- `symbol.rs` and `operator.rs` go at B3 with `edit.rs`; `import.rs` and
  `al-bootstrap/src/check.rs` go at B4 with the harness that uses them.

### The checker

Its value takes an optional second argument. `(check tree true)` checks the
root alone: its fields, its child count, and, for a `set`, its target's
kind. Each child needs only a `:kind`, and the children aren't checked. It
returns `""` or the message alone, with no path, since the path would hold
only the node. `(check tree)` is unchanged.

### The store

```fennel
(store.refs s ids)    ; [{:id ID :kind KIND} ...] for existing entities;
                      ; a missing one raises "nonexistent child entity: ID"
(store.insert s tree) ; the root's ID
```

`insert` takes a checked tree. A node with an `:id` is an existing entity
and is used as it is; every other node is inserted, children first and left
to right, as the Rust import numbered them. The whole tree goes in one
transaction, so a failure inserts nothing.

### The CLI

- `import FILE` (`-` for stdin) reads the file with `fennel.parser`, which
  doesn't evaluate it, and converts the forms to plain data: tables with
  string keys, sequences, strings, numbers, booleans, and the smallest
  integer's `(- -9223372036854775807 1)`. Any other form, a repeated key,
  and a file of other than one form are errors. Then it checks the whole
  tree, inserts it, and prints the root's ID. Errors read `couldn't read
  FILE` and `couldn't import FILE: MESSAGE`, the message followed by the
  checker's path when the checker refused it.
- Each `insert-*` command parses its arguments as clap does for the forms
  that `al help` documents, builds the node with `refs` as its children,
  checks it with `(check node true)`, inserts it, and prints its ID. A
  command line it can't parse goes to `al-rust`, so clap reports the usage
  error. `insert-op` takes Fennel's operators and `length`, which builds the
  `length` kind.

Messages come from the checker, so an insert command's errors now read as
import's do.

### Tests

The `al-cli/tests` already run the insert commands and `import` through
`bin/al`. `al-bootstrap/tests/fennel` gains `insert.fnl` for the store's
writes and the checker's one-node mode. The `db.rs` tests of the removed
checks go; the CLI tests cover the same refusals.
