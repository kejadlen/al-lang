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
- Toolchain written in Rust
- A Rust library owns the SQLite schema and exposes the API for AST
  manipulation, querying, and compilation; tools depend on the library, not the
  database directly
- The web-based visualizer lets a human search the codebase, select nodes, and
  build a subgraph view on the fly — a custom code map, not a file browser

## Getting started

See [docs/tutorial.md](docs/tutorial.md) to build the CLI and run your first
program.

## First milestone

- SQLite schema for the ECS-style AST store
- CLI to create, modify, and query AST nodes
- Compiler from the AST to Fennel source, run with `fennel` on Lua 5.4

## Open questions

- LLM-facing API for AST manipulation — tool calls, direct SQL, or something
  else?
- Schema details — which component tables, how to represent the full node type
  set
- Content hashing strategy — hash leaves then hash parents? Merkle tree?
- Self-hosting timeline
