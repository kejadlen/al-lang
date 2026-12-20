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

Inspired by Unison's content-addressed code storage.

## Design decisions so far

- A macro-free subset of Fennel, dynamically typed (static types are a future
  concern); see [Language](#language)
- AST stored in SQLite with an ECS-style schema: entities are AST nodes,
  components (name, children, literal value, hash) live in separate tables
- Content-addressed — nodes identified by hash, history intrinsic to storage
- Compiles to Fennel, which runs on Lua 5.4; there is no interpreter in Rust
- Self-hosting: the compiler is an Al program, and `just bootstrap` checks that
  it compiles itself to a fixed point
- The toolchain is moving out of Rust into Al. The `al` command
  (`bin/al`) is an Al program run under `fennel`, which reads the store
  through an Al store program on `lsqlite3` and runs the compiler, show,
  check, export, and outline programs. Commands not yet moved, the inserts,
  `import`, and the edits, go to the Rust binary `al-rust`, until Rust goes
  away; see the [checker](docs/plans/2026-12-20-checker-design.md),
  [export and outline](docs/plans/2026-12-20-export-outline-design.md), and
  [phase B](docs/plans/2026-12-20-phase-b-design.md) designs
- Programs are store data. The Al programs are kept as checked-in
  `al export` files, which `al import` loads and the `al` editing commands
  change in place
- A Rust library owns the SQLite schema and exposes the API for AST
  manipulation, querying, and export; tools depend on the library, not the
  database directly
- The web-based visualizer lets a human search the codebase, select nodes, and
  build a subgraph view on the fly — a custom code map, not a file browser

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
  `each`, and `for` (`insert-if`, `insert-do`, `insert-each`, and
  `insert-for`).
- Tables: sequence tables (`list`), key-value tables (`table`), `.` to
  read either, and `length` (`insert-list`, `insert-table`, `insert-dot`,
  and `insert-length`).
- Operators, spelled as in Fennel: `+ - * / // % .. = not= < > <= >= and
  or not` (`insert-op`).

The [node-kind contract](docs/plans/2026-12-18-bootstrap-design.md#contracts)
gives each kind's `show` form, Fennel output, and `export` shape. The
[tutorial](docs/tutorial.md) builds programs from them.

### Files

`al import` reads only the format that `al export` writes. It doesn't read
Fennel source text, so a `.fnl` file of ordinary Fennel can't be imported.
Build such a program with the insert commands, or write it in the export
format.

Before inserting anything, `al import` runs the checker, an Al program, on
the tree, so it needs `fennel` on `PATH`. The checker holds the rules for a
valid tree: node kinds, fields, child counts, symbols, and the refused macro
forms. An error names the path from the root to the node it is about, as
`al path` prints it:

```
invalid symbol "2x": each field starts with a letter or _ ...
do
  1: fn f [x]
    1: let [a]
      2 body: sym
```

`al import` refuses a file whose tree is more than 64 nodes deep, since the
checker gets the file as Fennel source and Lua's parser limits how deeply
table constructors nest. The compiler is about 30 deep. Commands that read
the store, such as `al export`, have no limit.

## Bootstrap

The Al-to-Fennel compiler is itself an Al program, and so are the programs
behind `al show`, `al import`'s checks, `al export`, `al tree`, and `al
path`. Stage 0 is not Rust: it is `al-bootstrap/seed.fnl`, a checked-in copy
of that compiler, compiled to Fennel by itself. The pieces are:

- `al-bootstrap/seed.fnl` is the seed. `al compile` embeds it, loads the
  subtree from the store, and runs the seed on it under `fennel`.
- `al-bootstrap/show.fnl`, `check.fnl`, `export.fnl`, `outline.fnl`,
  `store.fnl`, and `cli.fnl` are the show program, the checker, the export
  program, the outline program, the store, and the CLI, compiled by the seed.
  `bin/al` runs the CLI (through `al-bootstrap/run-cli.fnl`), which
  `require`s the others; `al-rust` embeds the checker for `al import`.
  `fennel` is therefore required at runtime; without it, `al` fails and says
  so.
- `al-bootstrap/programs/compiler.al.fnl` is the compiler's source, an Al
  program kept in the form `al export` prints. It is a function from a tree
  to Fennel source. `al import` loads it into a database, and
  [al-bootstrap/programs/README.md](al-bootstrap/programs/README.md) says how
  to edit it.
- `al-bootstrap/programs/show.al.fnl`, `check.al.fnl`, `export.al.fnl`,
  `outline.al.fnl`, `store.al.fnl`, and `cli.al.fnl` are the other
  programs' source, kept the same way.
- `al-bootstrap/driver.fnl` loads a compiled compiler and an exported tree,
  calls one on the other, and prints the result.
- `al-bootstrap/examples.fnl` holds example Al programs and their values,
  which `al-bootstrap/run-examples.fnl` checks a compiled compiler against.
- `al-bootstrap/bootstrap.sh` runs the stages. `just bootstrap` and
  `just reseed` build `al` and call it. It imports the programs into a fresh
  database and exports them before compiling them.

`just bootstrap` compiles the compiler with the seed (stage 1), compiles it
again with that result (stage 2), and once more (stage 3). It writes the stages
to `target/bootstrap` and exits nonzero unless `stage2.fnl` and `stage3.fnl`
are byte-identical and equal to the seed. The first equality is the fixed
point: a compiler compiled by itself produces the same compiler again. The
second means the seed is current. Both compare the compiler only with itself,
so it also compiles and runs the examples with stage 2 and fails unless each
gives its expected value. It then compiles each of the other programs with
the seed and fails unless the result equals its checked-in Fennel, such as
`al-bootstrap/show.fnl`, and runs the checker on all five programs, failing
if it rejects one. Comparisons ignore the generated files' `;;` header.

### Changing an Al program

The seed and the other programs' Fennel are generated, so a change to a
program's source in `al-bootstrap/programs` leaves them stale, and
`just bootstrap` fails and tells you to reseed:

1. Edit the program through the store: `al import` its source, change it with
   the editing commands, and `al export` it back over its file, as
   [al-bootstrap/programs/README.md](al-bootstrap/programs/README.md)
   describes.
2. Run `just reseed`. It compiles the compiler with the seed, then with each
   result, until a compiler compiles itself to itself, and writes that to
   `al-bootstrap/seed.fnl`, unless that compiler gets an example wrong. It
   gives up after five rounds. Then it compiles the other programs with the
   new seed into `al-bootstrap/show.fnl` and the rest.
3. Run `just bootstrap` to confirm, and commit the source with the generated
   files. `bin/al` reads them as they are, but `al-rust` embeds
   `check.fnl`, so rebuild it (`just bootstrap` does) before importing with
   a changed checker. A change to what a program
   prints also changes the text that the tests expect, so run `just test`
   too.

`al` is itself these programs, so a broken compiled program can break the
commands that would fix it. Restore the generated files with `jj restore` or
`git checkout`; `just reseed` compiles with `fennel` directly, so it still
works once the source is fixed.

If the change uses something the seed can't compile, such as a new node kind
in the compiler's own source, `just reseed` fails because the old seed's output
doesn't load. Land the change in two steps. First teach the compiler the new
feature without using it in its own source, and run `just reseed`, so the seed
learns the feature. Then use the feature and run `just reseed` again. To start
from a compiler other than the seed, pass its path:
`just reseed path/to/compiler.fnl`. The old seed can also compile a change
wrong in a way that carries over to the fixed point. Then the examples fail,
and the same two steps apply. A new compiler feature or edge case needs a new
example in `al-bootstrap/examples.fnl` for that check to cover it. The full
text is in the "When the seed
can't compile the compiler" section of
[al-bootstrap/bootstrap.sh](al-bootstrap/bootstrap.sh).

## Getting started

See [docs/tutorial.md](docs/tutorial.md) to build the CLI and run your first
program.

## Milestones

First milestone, done:

- SQLite schema for the ECS-style AST store
- CLI to create, modify, and query AST nodes
- Compiler from the AST to Fennel source, run with `fennel` on Lua 5.4

Second milestone, done: functions, let, strings, lists, and a compiler written
in Al that reaches a fixed point (see [Bootstrap](#bootstrap)).

Third milestone, done: Al is a macro-free subset of Fennel, with Fennel's
special forms as its node kinds (see [Language](#language)). The compiler and
the show program are rewritten in that subset.

## Open questions

- LLM-facing API for AST manipulation — tool calls, direct SQL, or something
  else?
- Schema details — which component tables, how to represent the full node type
  set
- Content hashing strategy — hash leaves then hash parents? Merkle tree?
