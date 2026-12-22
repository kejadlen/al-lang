# Al Lang

Exploring what a programming language looks like when humans never write code.

## Why

LLMs generate code as text, then a parser recovers the structure they already
had. Syntax errors, formatting debates, and ambiguous parses all stem from this
round-trip through text. Al skips it: LLMs manipulate the AST directly in a
SQLite database. No parser, no syntax errors by construction.

Humans still need to read the code. A read-only textual representation handles
that. Because the AST is the source of truth, structural diffs come free —
diffing trees rather than lines.

Inspired by Unison, which also stores code as structure, not text.

## Design decisions so far

- A macro-free subset of Fennel, dynamically typed (static types are a future
  concern); see [Language](#language)
- AST stored in SQLite: a `nodes` table, one row per node with its kind and
  its value or name, and `children` and `names` tables for its ordered
  children and names. The schema's checks refuse a kind, value, or name a
  node can't have. An earlier schema had a table per kind, ECS-style, which
  cost about ten queries a node to find its kind and couldn't promise a node
  had exactly one
- Nodes are identified by ID and edited in place, so a program's root keeps
  its ID through any number of edits. History and diffs come from the export
  files in version control. Content addressing, a node identified by its
  hash, would make every edit a new root, for deduplication and history Al
  doesn't need
- Compiles to Fennel, which runs on Lua 5.4
- Self-hosting: the compiler is an Al program, and `just bootstrap` checks that
  it compiles itself to a fixed point
- The toolchain is Al. The `al` command (`bin/al`) is an Al program run
  under `fennel`, which reads and writes the store through an Al store
  program on `lsqlite3` and runs the compiler, show, check, export, outline,
  and edit programs. The tests are Fennel; see the [checker](docs/plans/2026-12-20-checker-design.md),
  [export and outline](docs/plans/2026-12-20-export-outline-design.md), and
  [phase B](docs/plans/2026-12-20-phase-b-design.md) designs
- Programs are store data. The Al programs are kept as checked-in
  `al export` files, which `al import` loads and the `al` editing commands
  change in place
- The store program owns the SQLite schema and the reads and writes; the
  other programs go through it, not the database directly

## Language

Al is a subset of [Fennel][fennel] without macros. A program is a tree of
nodes in the store, and each node kind is one of Fennel's forms, with
Fennel's meaning. `al show` prints a program as the Fennel it is, and that
text runs to the same value as `al compile`'s output.

[fennel]: https://fennel-lang.org/

### Why Fennel without macros

Al's subject is the store and the edit model: programs are trees in SQLite,
edited structurally and never written as text. That model doesn't need a
language of its own, so Al takes its semantics from Fennel. An earlier Al
had its own: a prefix on every name, a `let` whose names all saw each other,
`++` for lists, and `==` for equality. Each of those had to be designed,
documented, and compiled, and each differed from a language that people and
LLMs already know. With Fennel's semantics, the node kinds are Fennel's
special forms, Lua's standard library is reachable by name, and the
compiler emits each node as the form it names.

Macros are left out because a macro rewrites code before the code runs.
With macros, the program that runs would differ from the tree in the store,
and the store's promises would stop holding: an edit to the tree, a diff of
two trees, and `al show`'s text would no longer describe what runs. So
`macro`, `macros`, `import-macros`, `eval-compiler`, and Fennel's other
macro forms are refused as names and as call heads, by the insert commands
and by `al import`.

### Node kinds

Each node kind has an insert command, as listed below:

- Literals: `int`, `bool`, `str`, and `nil` (`insert-literal`,
  `insert-bool`, `insert-string`, and `insert-nil`).
- Symbols, `sym` (`insert-sym`), such as `n`, `compile-node`, or the
  multi-symbol `table.insert`. A symbol compiles as written, so `tostring`
  and `table.insert` are Lua's.
- Functions and calls: `fn`, anonymous or named, where a name makes it
  recursive (`insert-fn`), and `call`, whose callee is any expression
  (`insert-call`).
- Bindings: Fennel's sequential `let`, and `local`, `var`, and `set`
  (`insert-let`, `insert-local`, `insert-var`, and `insert-set`).
- Control: `if` with any number of condition and branch pairs, `do`,
  `each`, `for`, and `while` (`insert-if`, `insert-do`, `insert-each`,
  `insert-for`, and `insert-while`).
- Tables: sequence tables (`list`), key-value tables (`table`), `.` to
  read either, and `length` (`insert-list`, `insert-table`, `insert-dot`,
  and `insert-length`).
- Operators, spelled as in Fennel: `+ - * / // % .. = not= < > <= >= and
  or not band bor bxor bnot lshift rshift` (`insert-op`).

The [node-kind contract](docs/plans/2026-12-18-bootstrap-design.md#contracts)
gives each kind's `show` form, Fennel output, and `export` shape. The
[tutorial](docs/tutorial.md) builds programs from them.

### Files

`al import` reads only the format that `al export` writes. It doesn't read
Fennel source text, so a `.fnl` file of ordinary Fennel can't be imported.
Build such a program with the insert commands, or write it in the export
format.

`al import` reads the file with Fennel's reader, which doesn't run it, and
refuses anything but tables, sequences, strings, integers, and booleans.
Before inserting anything, it runs the checker, an Al program, on the tree.
The checker holds the rules for a valid tree: node kinds, fields, child
counts, symbols, and the refused macro forms. The insert commands run the
same checker on the one node they make, so their errors read the same. An
import error names the path from the root to the node it is about, as `al
path` prints it:

```
invalid symbol "2x": each field starts with a letter or _ ...
do
  1: fn f [x]
    1: let [a]
      2 body: sym
```

A file inserts whole or not at all.

## Bootstrap

The Al-to-Fennel compiler is itself an Al program, and so are the programs
behind `al show`, the checks, `al export`, `al tree`, `al path`, and the
edits, and so are the store and the CLI. Stage 0 is `al-bootstrap/seed.fnl`,
a checked-in copy of that compiler, compiled to Fennel by itself. The pieces
are:

- `al-bootstrap/seed.fnl` is the seed. `al compile` loads the subtree from
  the store and runs the seed on it.
- `al-bootstrap/shared.fnl`, `show.fnl`, `check.fnl`, `export.fnl`,
  `outline.fnl`, `edit.fnl`, `store.fnl`, and `cli.fnl` are the shared
  program, the show program, the checker, the export program, the outline
  program, the edit program, the store, and the CLI, compiled by the seed.
  `bin/al` runs the CLI under `fennel` (through `al-bootstrap/run-cli.fnl`),
  and the CLI `require`s the others. The shared program holds the helpers
  that several programs use, the seed among them, and each of those
  `require`s it, so a compiled program loads the `shared.fnl` next to it.
- `al-bootstrap/programs/compiler.al.fnl` is the compiler's source, an Al
  program kept in the form `al export` prints. It is a function from a tree
  to Fennel source. [al-bootstrap/programs/README.md](al-bootstrap/programs/README.md)
  describes it and the other programs.
- `al-bootstrap/programs/shared.al.fnl`, `show.al.fnl`, `check.al.fnl`,
  `export.al.fnl`, `outline.al.fnl`, `edit.al.fnl`, `store.al.fnl`, and
  `cli.al.fnl` are the other programs' source, kept the same way.
- `al-bootstrap/driver.fnl` loads a compiled compiler and an exported tree,
  calls one on the other, and prints the result.
- `al-bootstrap/examples.fnl` holds example Al programs and their values,
  which `al-bootstrap/run-examples.fnl` checks a compiled compiler against.
- `al-bootstrap/bootstrap.sh` runs the stages, for `just bootstrap` and
  `just reseed`. It imports the programs into a fresh database with `al` and
  exports them before compiling them.

`just bootstrap` compiles the compiler with the seed (stage 1), compiles it
again with that result (stage 2), and once more (stage 3). It writes the stages
to `target/bootstrap` and exits nonzero unless `stage2.fnl` and `stage3.fnl`
are byte-identical and equal to the seed. The first equality is the fixed
point: a compiler compiled by itself produces the same compiler again. The
second means the seed is current. Both compare the compiler only with itself,
so it also compiles and runs the examples with stage 2 and fails unless each
gives its expected value. It then compiles each of the other programs with
the seed and fails unless the result equals its checked-in Fennel, such as
`al-bootstrap/show.fnl`, and runs the checker on every program, failing
if it rejects one. Comparisons ignore the generated files' `;;` header.

The seed quotes strings with the shared program's `string->fennel`, so
the fixed point is the seed and `al-bootstrap/shared.fnl` together: the
seed, loading `shared.fnl`, compiles the compiler to the seed and the
shared program to `shared.fnl`. `just reseed` compiles the two in turn
until neither changes.

### Changing an Al program

The seed and the other programs' Fennel are generated from the sources in
`al-bootstrap/programs`, so a change to a source leaves them stale, and
`just bootstrap` fails until `just reseed` regenerates them. A source changes
only through the store: it is imported, edited with the `al` commands, and
exported back over its file, so its diff shows only the edit and the lines
fnlfmt lays out again around it.
[docs/guide.md](docs/guide.md) shows how.

`al` is itself these programs, so a broken compiled program can break the
commands that would fix it. Restoring the generated files from version
control brings `al` back, and `just reseed` then works on the fixed source.

Each seed compiles the next compiler, so a change the seed can't compile,
such as a new node kind used in the compiler's own source, lands in two
steps: teach the compiler the feature and reseed, then use it. The same goes
for a change the seed compiles wrong, which a fixed point alone can't catch;
the examples in `al-bootstrap/examples.fnl` catch it, for what they exercise.
"When the seed can't compile the compiler" in
[al-bootstrap/bootstrap.sh](al-bootstrap/bootstrap.sh) has the details.

## Getting started

See [docs/tutorial.md](docs/tutorial.md) to set up the CLI and run your
first program, and [docs/guide.md](docs/guide.md) for how to change a program.
`just test` runs the tests in `al-bootstrap/tests`.

## Milestones

First milestone, done:

- SQLite schema for the AST store
- CLI to create, modify, and query AST nodes
- Compiler from the AST to Fennel source, run with `fennel` on Lua 5.4

Second milestone, done: functions, let, strings, lists, and a compiler written
in Al that reaches a fixed point (see [Bootstrap](#bootstrap)).

Third milestone, done: Al is a macro-free subset of Fennel, with Fennel's
special forms as its node kinds (see [Language](#language)). The compiler and
the show program are rewritten in that subset.

Fourth milestone, done: Al is self-hosted. The store, the CLI, and the tests
are Al programs or Fennel, and no Rust is left (see the
[phase B design](docs/plans/2026-12-20-phase-b-design.md)).

## Planned

- A web-based visualizer that lets a human search the codebase, select nodes,
  and build a subgraph view on the fly — a custom code map, not a file
  browser. None of it is built yet

## Open questions

- LLM-facing API for AST manipulation — tool calls, direct SQL, or something
  else?
