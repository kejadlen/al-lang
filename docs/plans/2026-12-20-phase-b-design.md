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

## B3 contracts

### Scope, as found at B3

`node.rs` uses `Symbol` and `Operator`, and `load.rs` needs `node.rs` for
the test harness, so `symbol.rs` and `operator.rs` stay until B4. The
program tests in `al-bootstrap/tests` also call `parents`, `set_child`,
`replace`, and `insert_child`. So B3 moves the edit commands and their
rules, and Rust keeps only what the harness calls:

- Every edit command runs in Al, so `al-rust` runs no command at all. It
  parses the command line, for `--help` and clap's usage errors, and says
  any command it parsed runs in the Al CLI. It no longer opens a database.
- `al-lib`'s `edit.rs` keeps `parents`, `set_child`, `replace`, and
  `insert_child` (with no name) as plain writes for the harness, with no
  checks; the rest of it goes, with its tests. `db.rs` loses the helpers
  only `edit.rs` used.

### The edit program

`al-bootstrap/programs/edit.al.fnl`, compiled to `al-bootstrap/edit.fnl`,
is pure like the checker. Its value is a function of a request that returns
`{:node NODE}`, the node as the edit leaves it, or `{:error MESSAGE}`:

```fennel
{:command "set-child" :node NODE :position N :child REF}
{:command "insert-child" :node NODE :position N :child REF :name NAME}
{:command "remove-child" :node NODE :position N}
{:command "replace" :node NODE :old ID :child REF}  ; every child that is OLD
{:command "set-value" :node NODE :value TEXT}
{:command "set-name" :node NODE :name NAME}         ; no name: a fn goes anonymous
{:command "set-op" :node NODE :op OP}
{:command "set-params" :node NODE :params [NAME ...]}
{:command "set-names" :node NODE :names [NAME ...]}
```

NODE is a node as `store.node` gives it, and a REF is one of `store.refs`.
The program refuses what `edit.rs` refused about the command: a kind the
command doesn't work on, a position the kind doesn't have, a `--name` that
is missing or extra, a value that doesn't parse, a name count that doesn't
match, and `length` or an unknown operator for `set-op`, with `edit.rs`'s
messages. What it refused about the tree, the checker now refuses: the CLI
checks the edited node with `(check node true)`, so a child count, a name,
a duplicate, or a `set` target reads as it does for the inserts.

### The store

```fennel
(store.node s id)          ; the node's fields, :id, and its children as refs
(store.within? s root id)  ; whether id is root or in root's subtree
(store.update s nodes)     ; rewrites each node's fields, children, and names
                           ; in place, in one transaction
```

### The CLI

Each edit command parses its arguments as clap does, loads the node with
`store.node`, runs the edit program, refuses a child that would contain its
new parent with `edit.rs`'s message, checks the node, and writes it with
`store.update`. `replace` does that for each parent of OLD, and refuses a
root with `edit.rs`'s message.

### Tests

`al-bootstrap/tests/fennel/edit.fnl` holds the edit program's cases, from
`edit.rs`'s tests, and the store's update. The `al-cli/tests` run the
commands end to end, as now.

## B4 contracts

B4 goes in four parts, each its own commit, so that the tests pass at
every one:

1. Help and usage errors move to Al, and `al-rust` goes.
2. The CLI tests in `al-cli/tests` move to Fennel, and `al-cli` goes.
3. The program tests in `al-bootstrap/tests` move to Fennel, and
   `al-bootstrap`'s Rust and `al-lib` go.
4. The Cargo workspace and the Rust toolchain go from the flake and the
   justfile.

### Help and the guide

`al` is used mostly by agents, so its documentation follows the rex and
ranger CLIs, split by what the reader needs (Diataxis):

- Reference: `al help`, `al help COMMAND`, and `al COMMAND --help` describe
  every command, its arguments and options, and what it refuses, as fully
  as clap did. The CLI holds one table of commands, grouped as `al help`
  lists them. Each entry gives the command's name, a one-line summary, any
  longer description, its arguments and options with a type and a line of
  help each, and the function that runs it. The parser, the help, and the
  usage errors all read that table, so they can't disagree.
- How-to: `docs/guide.md` shows how to find nodes, pick an edit, build
  subtrees, and change one of al's own programs. `al __internal skill`
  prints it, finding it through `AL_ROOT`, which `bin/al` sets, so the guide
  matches the checkout. `.claude/skills/al/SKILL.md` is a stub that sends
  agents there. The guide links to `al help` rather than repeating it.

A usage error prints `error: MESSAGE`, the command's usage line, and where
to get help, to stderr, and exits 2, as clap did. The messages follow
clap's: `unrecognized subcommand 'frob'`, `the following required arguments
were not provided`, `2 values required by '<ID> <ID>...'; only 1 was
provided`, `invalid value 'x' for '<POSITION>': expected ...`. An error from
running a command still prints `error: MESSAGE` and exits 1.

Until part 2, `al-cli` keeps its tests, with an empty library as the
package's one target.

### The CLI tests in Fennel

Part 2 moves them to `al-bootstrap/tests/fennel/cli*.fnl`, beside the
store's tests: `cli.fnl` for the insert commands, compile, show, export,
and the command line; `cli-edit.fnl` for import, tree, path, and the
edits; `cli-forms.fnl` for the Fennel-form kinds; `cli-programs.fnl` for
editing al's programs and bootstrapping a copy; and `cli-guide.fnl`, which
runs the guide's shell blocks. `harness.fnl` runs `bin/al` and the other
commands as subprocesses, with stdin, a working directory, and environment
variables, and evaluates compiled Fennel in its own process. `run.fnl` runs
any of the files, and until part 4 `tests/fennel.rs` runs each file as its
own test, so `cargo test` runs them in parallel.

### The program tests in Fennel, as found at part 3

Part 3 takes the Cargo workspace with it: once the program tests are
Fennel, no Rust is left to build, so `Cargo.toml` and the justfile's cargo
recipes go there too, and part 4 is only the flake. The tests are in
`al-bootstrap/tests/*.fnl`, with `support/harness.fnl` and
`support/from-fennel.fnl`, a test-only reader of Fennel source as Al
trees, so a test writes the program it means as Fennel. `run.fnl` runs
every file at once, each in its own `fennel` process, and `just test` runs
it. The compiler, show, check, and export tests hand the programs trees as
plain tables; the outline tests and the edits go through the store or `al`.
The cases of al-lib's own tests that still have a subject moved too: the
symbol rules and the sweep of `(fennel.syntax)` to the checker's tests,
and the reader's cases to `cli-import.fnl`, against the Al `import`.

### Done

Part 4 drops the Rust toolchain from the flake, which now gives only
`just` and Lua 5.4 with `fennel` and `lsqlite3`. Phase B is done: no Rust
is left in Al.
