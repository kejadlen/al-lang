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
- Toolchain written in Rust
- A Rust library owns the SQLite schema and exposes the API for AST
  manipulation, querying, and compilation; tools depend on the library, not the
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

The Al-to-Fennel compiler is itself an Al program. The pieces are:

- `al-lib` holds the stage-0 compiler (`al compile`), written in Rust.
- The `al-bootstrap` crate holds the compiler as an Al program. Its
  `build-compiler DB-PATH` binary inserts the program through the `al-lib` API
  and prints the root entity ID. The program is a function from an exported
  tree to Fennel source.
- `al-bootstrap/driver.fnl` loads a compiled compiler and an exported tree,
  calls one on the other, and prints the result.
- `just bootstrap` builds the compiler into `target/bootstrap` and compiles it
  twice with itself. It exits nonzero unless `stage2.fnl` and `stage3.fnl` are
  byte-identical.

That equality is the fixed point: a compiler compiled by itself produces the
same compiler again, so the Rust emitter is no longer needed to get a working
one. The Al compiler emits exactly the text that `al compile` emits, so
`stage1.fnl` and `stage2.fnl` are identical too, and a test compares the two
compilers' output on example programs that cover the language.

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
