# Checker design

## Goal

Move the rules that say what a valid tree is out of Rust and into an Al
program, as the first step of taking Al's tooling out of Rust. Rust keeps
the store for now; a later step gives Al its own SQLite interface, and Rust
goes away. The checker has to work unchanged in that future, so it is a
pure function of tree data and never touches the store.

## Capabilities

1. One Al program, the checker, holds the rules for a valid tree: node
   kinds, fields, child counts, the symbol grammar, operators and their
   arity, `set` targets, and the refused macro forms. Given an exported tree
   as Fennel data, it says that the tree is valid or gives the first error.
2. `al import` runs the checker before inserting anything, and Rust's own
   copy of those rules in `al-lib/src/import.rs` goes away.
3. The seed compiles the checker to a checked-in `al-bootstrap/check.fnl`,
   and `just bootstrap` fails when that file is stale, as it does for
   `show.fnl`.

An error names the path from the root to the failing node, as `al path`
does. It has no line and column: a program is a tree in the store, and a
position in a file doesn't mean anything there.

Out of scope: the insert commands keep their Rust checks until Al talks to
SQLite itself, so the rules are in two places until then, and the checker
is the one to keep. No new rule goes into Rust. The outline, export layout,
and edits move later.

## Components

- `al-bootstrap/programs/check.al.fnl`, the checker, written in the same
  style as the compiler and the show program.
- `al-bootstrap/check.fnl`, the checker compiled by the seed, embedded in
  the `al` binary like `show.fnl`.
- `al_bootstrap::check`, which runs the checker with `fennel::apply`, beside
  `compile` and `show`.
- `al_lib::import`, reduced to a reader (text to plain data, refusing
  anything but data) and an insert of checked data.
- `al import` in al-cli, which reads, checks, and inserts. It is the one
  place that sees both crates, since al-bootstrap depends on al-lib.

## Interactions

`al import FILE`:

1. `al_lib::import::read` reads the text. It refuses anything that isn't
   data in the export format's syntax (bad escapes, integers past 64 bits,
   duplicate keys, nesting past the depth limit, more than one tree), and
   knows nothing of node kinds.
2. `al_bootstrap::check::check` runs the checker on the same text.
   `fennel::apply` puts the tree's text in Fennel source, so only text the
   reader accepted may reach it; anything else could run as code.
3. `Database::insert` inserts the tree in one transaction and returns the
   root's ID.

The checker returns `""` for a valid tree. Otherwise it returns the message,
a newline, and the path. A checker that fails (a bug in it) makes `fennel`
fail, which is `fennel::Error`, not an error in the tree. Rust doesn't parse
the checker's text: `al import` prints it after `couldn't import FILE: `.

`just bootstrap` also runs the checker on the compiler, the show program,
and the checker, and fails when it rejects one.

When Al reads files itself, `fennel.parser`, which reads without
evaluating, replaces the Rust reader, and Al writing to SQLite replaces the
insert. The checker doesn't change.

## Contracts

### Rust

```rust
// al_lib::import
pub struct Data { /* the text and its datum; only `read` makes one */ }
pub fn read(src: &str) -> Result<Data>;
impl Database {
    /// Inserts a checked tree. A shape it can't map is `MalformedTree`.
    pub async fn insert(&self, data: &Data) -> Result<i64>;
    /// `read` then `insert`, unchecked: for trees that come from `export`.
    pub async fn import(&self, src: &str) -> Result<i64>;
}

// al_bootstrap::check
pub const CHECK: &str = include_str!("../check.fnl");
pub fn check(data: &Data) -> Result<(), CheckError>;
pub enum CheckError { Invalid(String), Fennel(fennel::Error) }
```

`check` takes `Data`, not text, so the reader has always seen what the
checker evaluates.

### The checker

Its value is a function of one tree that returns a string.

The path is one line per node from the root to the failing node, indented
two spaces per level. A line is the node's label in its parent, as `al
path` prints it (the position, then the role where the parent's children
have roles: a let's binding name or `body`, a table's key, `iterator`,
`start`, `stop`, `step`, `target`, `value`), then the kind and, for an
ancestor, its fields as the outline shows them. The root has no label. The
failing node's line has only its label and kind.

The checker checks a node's own fields and child count before its children,
children in order, and stops at the first error. It refuses, with the
messages that `import.rs` and `symbol.rs` gave:

- a node that isn't a table with a string `:kind`, or whose kind is none of
  `int`, `bool`, `str`, `nil`, `sym`, `if`, `call`, `list`, `length`, `fn`,
  `let`, `do`, `local`, `var`, `set`, `each`, `for`, `table`, `.`, or an
  operator;
- a missing field, a field of the wrong type, or a field the kind doesn't
  have; an `:int` whose value isn't an integer (`math.type`);
- `:names`, `:params`, `:keys`, or `:children` that isn't a sequence (a
  table whose keys are exactly 1 to n), a repeated name or key, and a `let`
  or `each` with no names;
- a child count the kind doesn't allow, including an operator's arity;
- a `set` whose target is not a `sym` or a `.`;
- a symbol outside the grammar, a multi-symbol where a name is bound, a
  Fennel special form, built-in macro, or literal used as a symbol, and a
  macro form, including at the head of a multi-symbol.

Fennel reads `[]` and `{}` as the same empty table, so the checker can't
tell them apart and accepts either where a sequence goes. The reader catches
duplicate keys, which a Lua table can't hold.

The checker uses only Lua's standard library by name.

### Bootstrap and tests

`bootstrap.sh` keeps a list of the programs it compiles besides the
compiler (`show`, `check`), each to `DIR/NAME.fnl`, and checks them all
current. Its source check runs `check.fnl` on the three sources.

`al-bootstrap/tests/check.rs` holds one case per rule: a tree, the message,
and the path. `programs.rs` checks that the checker accepts the programs and
every example. `symbol.rs` and `operator.rs` keep their tests while the
insert commands keep their checks.
