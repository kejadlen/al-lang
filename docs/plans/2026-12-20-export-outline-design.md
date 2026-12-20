# Export and outline design

## Goal

Move the export layout and the outline (`al tree` and `al path`) out of
Rust into Al programs, the second step after the
[checker](2026-12-20-checker-design.md) toward taking Al's tooling out of
Rust. Rust keeps the store and hands trees to the Al programs in one format,
which Al will build itself once it reads SQLite.

## Capabilities

1. One loaded-tree format carries a tree from the store to every Al
   program: the export format's node tables with each node's entity ID as
   `:id`, on one line with no comments. Rust's part is writing it.
2. An Al export program turns a loaded tree into the export file `al
   export` prints, byte for byte what Rust wrote, so the checked-in
   programs and the tests of exact layouts don't change.
3. An Al outline program draws `al tree` from a loaded tree and an optional
   depth, and `al path` from chains of ancestors that Rust finds, since
   walking up to the parents is a store query.
4. The compiler and the show program read the loaded tree directly. The
   checker stays on files: a loaded tree came from the store, which only
   holds valid trees.
5. `just bootstrap` compiles all five programs, keeps their Fennel current,
   and runs the checker on all of them.

Out of scope: the edit commands, `al parents`, and the insert commands'
checks, which stay in Rust until Al reaches SQLite.

## Components

- `al-lib/src/load.rs`: `Database::load` and `Database::chains`, which
  replace `export.rs` and `outline.rs`.
- `al-bootstrap/programs/export.al.fnl` and `outline.al.fnl`, compiled by
  the seed to `al-bootstrap/export.fnl` and `outline.fnl`, which the `al`
  binary embeds.
- `al_bootstrap::export` and `al_bootstrap::outline`, which run them with
  `fennel::apply`, as `compile`, `show`, and `check` do.

## Interactions

`al export ID`: `load(ID)`, then the export program, then print.

`al tree ID [--depth N]`: `load(ID)`, then the outline program on
`{:tree TREE :max-depth N}` (`nil` without a depth).

`al path ID`: `chains(ID)`, then the outline program on what it returns.

`al compile` and `al show`: `load(ID)`, then the seed or the show program.

Rust writes the loaded tree and the chains, so their text is always data
when `apply` puts it in Fennel source.

## Contracts

### Rust

```rust
// al_lib::load
pub const MAX_TREE_DEPTH: usize = 64;
pub const MAX_PATHS: usize = 20;
impl Database {
    pub async fn load(&self, id: i64) -> db::Result<String>;
    pub async fn chains(&self, id: i64) -> edit::Result<String>;
}
// al_bootstrap::export
pub async fn export(db: &Database, id: i64) -> fennel::Result<String>;
// al_bootstrap::outline
pub async fn outline(db: &Database, id: i64, max_depth: Option<usize>) -> outline::Result<String>;
pub async fn path(db: &Database, id: i64) -> outline::Result<String>;
```

A loaded node is `{:id ID :kind KIND FIELDS... :children [...]}`, with the
fields of the export format in its order. A leaf (`int`, `bool`, `str`,
`nil`, `sym`) has no `:children`. Every other node has them, `[]` when
there are none.

`chains` returns `{:chains [CHAIN ...] :more BOOL :limit 20}`. A chain is a
sequence of node heads, a loaded node without `:children`, from a root down
to the node. Each head but the last has `:position`, where the next node in
the chain sits among its children.

### Depth

Lua's parser can't read table constructors nested much past 190 levels, and
a loaded tree takes two per node, so the Al programs can be handed trees at
most about 95 nodes deep. `load` refuses a tree deeper than
`MAX_TREE_DEPTH`, 64, with `TooDeep`, and `al import` refuses a file nested
deeper than that. The compiler is about 30 deep. The limit comes from
passing trees as source text, so it goes away when Al builds the tables
from SQLite.

### The programs

The export program's value is a function of a loaded tree that returns the
export text with no trailing newline, laid out as before: no indentation, a
line per leaf, per head ending `:children [`, and per `]}`, `; NAME` before
a let's values and `; in` before its body, and a table's key before each
value.

The outline program's value is a function of a request: `{:tree TREE
:max-depth N}` gives the outline, and a `chains` result gives the paths,
headed `path N of M` when there are several and followed by a note when
some were left out.

### Shared helpers

Al has no library, so the programs copy what they share: `string->fennel`
(all five), `map`, `plain-forms`, and `as-written` (the compiler and the
show program), `label-in` (the checker and the outline program), and
`leaf?` (the checker and the export program). A test in
`al-bootstrap/tests/programs.rs` fails when two copies differ. The checker's
`quote-string` was renamed `string->fennel` to join them.

### Tests

The layout and outline tests moved from `al-lib` to
`al-bootstrap/tests/export.rs` and `outline.rs`, unchanged in what they
expect, and run the Al programs. `al-lib` compares trees with a test-only
`shape`, the loaded tree without IDs.
