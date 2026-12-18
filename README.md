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

- Functional, dynamically typed (static types are a future concern)
- AST stored in SQLite with an ECS-style schema: entities are AST nodes,
  components (name, children, literal value, hash) live in separate tables
- Content-addressed — nodes identified by hash, history intrinsic to storage
- Compiles to Fennel, which runs on Lua 5.4; there is no interpreter in Rust
- Self-hosting: the compiler is an Al program, and `just bootstrap` checks that
  it compiles itself to a fixed point
- Toolchain written in Rust, which stores and edits the AST but does not
  compile or show it: the compiler and `al show` are Al programs run under
  `fennel`
- Programs are store data. The compiler and the show program are kept as
  checked-in `al export` files, which `al import` loads and the `al` editing
  commands change in place
- A Rust library owns the SQLite schema and exposes the API for AST
  manipulation, querying, and export; tools depend on the library, not the
  database directly
- The web-based visualizer lets a human search the codebase, select nodes, and
  build a subgraph view on the fly — a custom code map, not a file browser

## Language

Al programs are trees of the following node kinds:

- Integers, booleans, arithmetic and comparison operators, and `if`
- Functions (`fn`), variable references, and calls whose callee is any
  expression
- Recursive `let`, which binds one or more names that can see each other
- Strings, with concatenation, `int->string`, and `string->fennel`
- Lists (indexed from 1), `length`, `concat`, and field access on tables

Names are lowercase and hyphenated, such as `compile-node`. The words `fn`,
`let`, `if`, `true`, and `false` are reserved. Compiled Fennel prefixes every
name with `al-`, so Al names never collide with Fennel or Lua names.

The [export contract](docs/plans/2026-12-18-bootstrap-design.md#contracts)
lists every node kind, its `show` form, its Fennel output, and its `export`
shape.

## Bootstrap

The Al-to-Fennel compiler is itself an Al program, and so is `al show`. Stage 0
is not Rust: it is `al-bootstrap/seed.fnl`, a checked-in copy of that compiler,
compiled to Fennel by itself. The pieces are:

- `al-bootstrap/seed.fnl` is the seed. `al compile` embeds it, exports the
  subtree, and runs the seed on the export under `fennel`. `fennel` is
  therefore required at runtime; without it, `al compile` fails and says so.
- `al-bootstrap/show.fnl` is the show program compiled by the seed. `al show`
  embeds it, exports the subtree, and runs it under `fennel` the same way, so
  `al show` needs `fennel` too.
- `al-bootstrap/programs/compiler.al.fnl` is the compiler's source, an Al
  program kept in the form `al export` prints. It is a function from an
  exported tree to Fennel source. `al import` loads it into a database, and
  [al-bootstrap/programs/README.md](al-bootstrap/programs/README.md) says how
  to edit it.
- `al-bootstrap/programs/show.al.fnl` is the show program's source, kept the
  same way.
- `al-bootstrap/driver.fnl` loads a compiled compiler and an exported tree,
  calls one on the other, and prints the result.
- `al-bootstrap/examples.fnl` holds example Al programs and their values,
  which `al-bootstrap/run-examples.fnl` checks a compiled compiler against.
- `al-bootstrap/bootstrap.sh` runs the stages. `just bootstrap` and
  `just reseed` build `al` and call it. It imports both programs into a fresh
  database and exports them before compiling them.

`just bootstrap` compiles the compiler with the seed (stage 1), compiles it
again with that result (stage 2), and once more (stage 3). It writes the stages
to `target/bootstrap` and exits nonzero unless `stage2.fnl` and `stage3.fnl`
are byte-identical and equal to the seed. The first equality is the fixed
point: a compiler compiled by itself produces the same compiler again. The
second means the seed is current. Both compare the compiler only with itself,
so it also compiles and runs the examples with stage 2 and fails unless each
gives its expected value. It then compiles the show program with the seed and
fails unless the result equals `al-bootstrap/show.fnl`. Comparisons ignore the
generated files' `;;` header.

### Changing the compiler or the show program

The seed and `show.fnl` are generated, so a change to a program's source
(`al-bootstrap/programs/compiler.al.fnl` or `show.al.fnl`) leaves them stale,
and `just bootstrap` fails and tells you to reseed:

1. Edit the program through the store: `al import` its source, change it with
   the editing commands, and `al export` it back over its file, as
   [al-bootstrap/programs/README.md](al-bootstrap/programs/README.md)
   describes.
2. Run `just reseed`. It compiles the compiler with the seed, then with each
   result, until a compiler compiles itself to itself, and writes that to
   `al-bootstrap/seed.fnl`, unless that compiler gets an example wrong. It
   gives up after five rounds. Then it compiles the show program with the new
   seed into `al-bootstrap/show.fnl`.
3. Run `just bootstrap` to confirm, and commit the source with the new seed
   and `show.fnl`. A change to what the compiler or show prints also changes
   the text that the tests expect, so run `just test` too.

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

## Open questions

- LLM-facing API for AST manipulation — tool calls, direct SQL, or something
  else?
- Schema details — which component tables, how to represent the full node type
  set
- Content hashing strategy — hash leaves then hash parents? Merkle tree?
