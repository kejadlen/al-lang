# Bootstrap design

## Goal

Make Al self-hosting: the Al-to-Fennel compiler is itself an Al program, and it
compiles itself. Fennel is the intermediate language and Lua 5.4 is the runtime.
The Rust tree-walking interpreter goes away; Rust stays as the tooling that
stores and edits the AST, and no Rust code compiles or shows a tree. Stage 0 is
a checked-in seed; see [Seed](#seed).

## Capabilities

1. Stage 0, the checked-in seed, compiles an AST subtree to Fennel source, and
   `fennel` runs the result on Lua.
2. The language grows until a compiler can be written in it: named functions,
   recursion, let bindings, strings, a list or table type, and string building.
3. The compiler is an Al program, kept as a checked-in `al export` file that
   `al import` loads into a database and the editing commands change in place.
   `al show` is an Al program too.
4. A fixed point marks success: stage 1 compiles the compiler to stage 2, stage 2
   compiles it to stage 3, and stage 2 and stage 3 are byte-identical.

Out of scope: static types, Merkle IDs, the visualizer, and d3j-based diffing.
Al needs no I/O primitives; see [Interactions](#interactions).

## Components

- The `al-lib` store stays SQLite and stays the source of truth. It gains node
  kinds as features land.
- `al-bootstrap/seed.fnl` is stage 0: the self-hosted compiler, compiled by
  itself. `al compile` runs it under `fennel`; no Rust code emits Fennel for
  AST nodes. See [Seed](#seed).
- `export` in `al-lib` serializes a subtree as a Fennel table literal. That
  format is the self-hosted compiler's input contract, and `import` reads it
  back, so it is also how a program is stored in the repository.
- The editing commands change a stored tree in place and keep entity IDs, so a
  program's root ID survives any number of edits. See [CLI](#cli).
- The runtime is Fennel on Lua 5.4, provided by the flake. Al primitives map
  directly onto Lua's standard library, with no prelude until one is needed.
- The compiler is an Al program: a pure function from an exported tree to a
  string of Fennel source. Its source is
  `al-bootstrap/programs/compiler.al.fnl`, in the form `al export` prints.
- The show program, `al-bootstrap/programs/show.al.fnl`, is a pure function
  from an exported tree to the text `al show` prints. `al-bootstrap/show.fnl`
  is that program compiled by the seed, and `al show` runs it under `fennel`
  the way `al compile` runs the seed. The two programs and how to edit them
  are described in
  [al-bootstrap/programs/README.md](../../al-bootstrap/programs/README.md).
- `driver.fnl` is glue, not Al. It loads a compiled compiler and an exported
  tree, calls one on the other, and prints the result.
- A `just` recipe builds each stage and checks the fixed point.

## Interactions

Every compiled program is a Fennel module whose value is its root expression's
value. For the compiler, that value is its compile function.

The following commands build and check the bootstrap:

```sh
al --db compiler.db import al-bootstrap/programs/compiler.al.fnl   # prints the root ID
al --db compiler.db export <compiler-id> > compiler.fnl
fennel driver.fnl seed.fnl compiler.fnl > stage1.fnl     # stage 0 compiles
fennel driver.fnl stage1.fnl compiler.fnl > stage2.fnl   # stage 1 compiles
fennel driver.fnl stage2.fnl compiler.fnl > stage3.fnl   # stage 2 compiles
diff stage2.fnl stage3.fnl                               # the fixed point
diff stage2.fnl seed.fnl                                 # the seed is current
```

`just bootstrap` runs these through `al-bootstrap/bootstrap.sh`, importing the
source into a fresh database first. The seed should equal `stage2.fnl` and
`stage3.fnl`, ignoring its `;;` header. The same script then compiles the show
program with the seed and fails unless the result equals `show.fnl`.

The driver keeps parsing out of Al. Reading the export from stdin as text would
mean writing a parser in Al, which is the step Al exists to skip:

```fennel
(local fennel (require :fennel))
(let [[compiler-path tree-path] arg
      compile (fennel.dofile compiler-path)
      tree (fennel.dofile tree-path)]
  (print (compile tree)))
```

## Contracts

Each language feature's design rationale is in the commit that added it. This
section is the reference for the node kinds that exist now. Al is a subset of
Fennel without macros: every node kind is a Fennel form with Fennel's
semantics. The README's [Language](../../README.md#language) section says
why.

### Symbols

A symbol names a parameter, a binding, or a value in scope, such as a Lua
global. A symbol is one or more fields joined by `.`, as in `n`,
`compile-node`, `empty?`, or `table.insert`. Each field starts with an ASCII
letter or `_`, then has letters, digits, and `_ - ! ? * + < > = / %`.
Symbols are case-sensitive.

A symbol in a binding position (a `fn`'s parameters or name, or a name bound
by `let`, `local`, `var`, `each`, or `for`) is a single field. A `sym` node
may be a multi-symbol.

The store refuses the following as symbols:

- Fennel's macro forms: `macro`, `macros`, `import-macros`,
  `require-macros`, `eval-compiler`, `macrodebug`, `quote`, `unquote`, and
  any multi-symbol whose first field is one. The error says that Al has no
  macros.
- Fennel's other special forms and built-in macros, such as `if`, `fn`,
  `when`, and `match`.
- `nil`, `true`, and `false`, which are literals.

Because a call's head is a `sym` node, these rules also refuse a macro form
as a call head. The insert commands, the edit commands, and `al import` all
apply them.

Compiled Fennel uses each symbol as written, with no prefix, so `tostring`
and `table.insert` are Lua's. A symbol that nothing binds and that isn't a
global fails when Fennel loads the output, with Fennel's "unknown
identifier" error.

### Node kinds

The following table lists every node kind with its `show` form, its Fennel
output, and the `al` command that inserts it. In the `compile` column, `a`,
`b`, and the other letters stand for already compiled children, and `...`
for any number more:

| Kind     | `show`                               | `compile`               | Insert command   |
|----------|--------------------------------------|-------------------------|------------------|
| `int`    | `42`                                 | `42`                    | `insert-literal` |
| `bool`   | `true`                               | `true`                  | `insert-bool`    |
| `str`    | `"text"`                             | a Fennel string literal | `insert-string`  |
| `nil`    | `nil`                                | `nil`                   | `insert-nil`     |
| `sym`    | `n`                                  | `n`                     | `insert-sym`     |
| `if`     | `(if c t ...)`                       | `(if c t ...)`          | `insert-if`      |
| `call`   | `(f x ...)`                          | `(f x ...)`             | `insert-call`    |
| `list`   | `[a b ...]`                          | `[a b ...]`             | `insert-list`    |
| `length` | `(# l)`                              | `(length l)`            | `insert-length`  |
| `fn`     | `(fn name [p ...] body ...)`         | the same                | `insert-fn`      |
| `let`    | `(let [n v ...] body ...)`           | the same                | `insert-let`     |
| `do`     | `(do body ...)`                      | the same                | `insert-do`      |
| `local`  | `(local n v)`                        | the same                | `insert-local`   |
| `var`    | `(var n v)`                          | the same                | `insert-var`     |
| `set`    | `(set target v)`                     | the same                | `insert-set`     |
| `each`   | `(each [n ... iter] body ...)`       | the same                | `insert-each`    |
| `for`    | `(for [n start stop step] body ...)` | the same                | `insert-for`     |
| `table`  | `{"key" v ...}`                      | the same                | `insert-table`   |
| `.`      | `(. t k ...)`                        | the same                | `insert-dot`     |
| operator | `(+ a b ...)`                        | the same                | `insert-op`      |

The smallest integer, -9223372036854775808, shows and compiles as
`(- -9223372036854775807 1)`, because Lua reads the literal as a float
before negating it. A `table`'s keys show and compile as Fennel string
literals.

An unknown `:kind` in an exported tree compiles and shows as
`(unknown-node-kind "kind")`. Fennel fails to load that output, because
`unknown-node-kind` is an unknown identifier.

#### Shapes

Each kind's children and fields are as follows:

- `if` has a condition and a branch, then any number of further condition
  and branch pairs, then an optional else. Without an else, its value is
  `nil` when no condition holds.
- `call` has a callee, which is any expression, then zero or more
  arguments.
- `list` has zero or more elements. `length` has one child.
- `fn` has zero or more parameters, an optional name, and one or more body
  expressions. A name makes the function recursive, and Fennel also binds
  the name where the function is defined.
- `let` has one or more bindings, each a name and a value, then one or more
  body expressions. Bindings are made in order, so each value sees the names
  before it.
- `do`, `each`, and `for` have one or more body expressions.
- `local` and `var` have a name and one value. A `var` is a local that `set`
  can change.
- `set` has a target and a value. The target is a `sym` (a `var`, or a field
  through a multi-symbol such as `t.x`) or a `.` node.
- `each` has one or more names and an iterator expression, such as a call to
  `ipairs`.
- `for` has a name, a start, a stop, and a step. The step is always stored;
  a literal 1 counts by one.
- `table` has zero or more entries, each a string key and a value. Keys are
  any text.
- `.` has a table, then one or more keys, each read from the value before
  it.

The names of one `fn`'s parameters, of one `let`, and of one `each` must
differ, and so must the keys of one `table`. This is stricter than Fennel,
which allows rebinding a name within one form.

#### Operators

Each operator is a node kind of its own, spelled as in Fennel, with
Fennel's meaning. The following table gives each operator's operand count:

| Operators                             | Operands  |
|---------------------------------------|-----------|
| `+ * / // .. = not= < > <= >= and or` | 2 or more |
| `-`                                   | 1 or more |
| `%`                                   | exactly 2 |
| `not`                                 | exactly 1 |

`-` with one operand is negation. `/` is Lua's float division and `//` its
floor division. `insert-op length` inserts a `length` node.

Integers follow Lua 5.4: `//` floors (`(// -7 2)` is `-4`), overflow wraps,
and `//` or `%` by integer zero is a Lua error. Al is dynamically typed, and
no operation checks its operands' types.

#### Strings

A `str` is any Unicode text. String literals escape backslash, double
quote, and newline as `\\`, `\"`, and `\n`. Every other ASCII control
character becomes a three-digit decimal escape such as `\009`. Non-ASCII
text passes through as UTF-8. Fennel's own forms work on strings: `..`
joins them, `=` and `not=` compare them by content, and `length` counts
bytes. Lua's string library is reachable as `sym` nodes, such as
`tostring` and `string.gsub`.

### `al_bootstrap::compile::compile(db, entity_id) -> Result<String>`

Exports the subtree and runs the seed on it under `fennel`, which must be on
`PATH`. Returns a Fennel expression for the subtree, as the node-kinds table
lists. Loaded with `fennel`, the expression's value is the value of the root
node. It lives in `al-bootstrap`, not `al-lib`, so that the dependency graph
is `al-cli` to `al-bootstrap` to `al-lib`, and `al-lib` never depends on a file
that tooling built on `al-lib` generates.

### `export(entity_id: i64) -> Result<String>`

Returns the subtree as an export file: the header line
`;; al export format 2`, then the tree as a Fennel table literal. Fennel
reads the header as a comment. This format is the input contract of the
self-hosted compiler and of the show program. `export_tree` returns the
tree without the header.

Every node is a table with a `:kind`, the Fennel form it is. A kind that is
a word is a keyword, such as `:each`. Any other kind is a quoted string,
such as `"."` or `"not="`. Children are positional, in the store's order,
in `:children`. Leaves have no `:children`.

The following table gives each kind's fields and its children:

| `:kind`    | Fields                                                    | `:children`                                     |
|------------|-----------------------------------------------------------|-------------------------------------------------|
| `:int`     | `:value`, an integer                                      | none                                            |
| `:bool`    | `:value`, `true` or `false`                               | none                                            |
| `:str`     | `:value`, a string                                        | none                                            |
| `:nil`     | none                                                      | none                                            |
| `:sym`     | `:name`, a string                                         | none                                            |
| `:if`      | none                                                      | condition, branch, more pairs, an optional else |
| `:call`    | none                                                      | the callee, then the arguments                  |
| `:list`    | none                                                      | the elements                                    |
| `:length`  | none                                                      | the list                                        |
| `:fn`      | `:params`, a sequence of strings; `:name` when it has one | the body expressions                            |
| `:let`     | `:names`, a sequence of strings                           | one value per name, in order, then the body     |
| `:do`      | none                                                      | the body expressions                            |
| `:local`   | `:name`, a string                                         | the value                                       |
| `:var`     | `:name`, a string                                         | the value                                       |
| `:set`     | none                                                      | the target, then the value                      |
| `:each`    | `:names`, a sequence of strings                           | the iterator, then the body                     |
| `:for`     | `:name`, a string                                         | start, stop, step, then the body                |
| `:table`   | `:keys`, a sequence of strings                            | one value per key, in order                     |
| `"."`      | none                                                      | the table, then the keys                        |
| `"+"` etc. | none                                                      | the operands                                    |

The smallest integer is written as `(- -9223372036854775807 1)`, and
`import` accepts exactly that list as the smallest integer.

Names and symbols are quoted strings and need no escaping, because the
symbol grammar excludes characters that need it. String values and table
keys use the escaping above. For example,
`(let [double (fn [n] (* n 2))] (double 21))` exports as:

```fennel
;; al export format 2
{:kind :let :names ["double"] :children [
; double
{:kind :fn :params ["n"] :children [
{:kind "*" :children [
{:kind :sym :name "n"}
{:kind :int :value 2}
]}
]}
; in
{:kind :call :children [
{:kind :sym :name "double"}
{:kind :int :value 21}
]}
]}
```

The layout keeps the diff of an edit to the nodes the edit touched. No
line's text depends on where its node sits in the tree, so nothing is
indented. After the header, each line is one of:

- A leaf, such as `{:kind :int :value 2}`.
- A node's head, ending in `:children [`, or the whole node when it has no
  children, ending in `:children []}`.
- `]}`, which closes one node.
- A comment before a child: `; NAME` before each value of a `:let` and
  `; in` before its first body expression, and the key as a Fennel string,
  such as `; "kind"`, before each value of a `:table`. Without indentation,
  these show where each binding or entry starts. `import` ignores comments.

So wrapping a node in a new one only adds the new node's lines, removing a
wrapper only removes its lines, and changing a field changes only its node's
head line or leaf line. The price is that nesting is visible only through
brackets. `al tree` and `al show` print the indented views. A line diff can
still slide an added line past an identical neighbor, such as another `]}`,
but every hunk of a wrap adds lines and removes none.

### `import`

`al import FILE` reads an export file (`-` reads stdin), inserts a new node
for every occurrence, and prints the root's entity ID. A tree that shared
nodes comes back as an equivalent tree with more entities, and its export is
identical. A small Rust reader parses the file, not `fennel`, so import
needs no `fennel` on `PATH` and reports errors with a line and column. The
whole tree is checked before the first insert, so a bad file leaves the store
unchanged.

`al import` reads only the export format. The reader accepts the Fennel
syntax that the format needs, in any layout: tables with string keys,
sequences, strings, keywords, decimal integers, the smallest-integer
subtraction, `true`, `false`, and `;` comments. It doesn't read Fennel
source text, so an ordinary `.fnl` program can't be imported.

The file's first line must be the header, `;; al export format 2`:

- A file without the header is refused as an export from before the Fennel
  subset. Its `fn`, `let`, and `var` nodes meant something else then: a
  `let`'s names all saw each other, and a `var` was a reference. The error
  says how to port it.
- A header with another format number is refused, and the error names the
  format this `al` reads.
- A hand-written file needs the header too.

Al's removed kinds (`op`, `strop`, `index`, `field`, and `concat`) fail at
their `:kind`, and the error names the Fennel form to write instead. A
`:var` with no value, which is Al's old reference, fails with an error saying
that a reference is now a `sym`.

### Databases

The store sets SQLite's `PRAGMA user_version` to 2 when it creates a
database's tables. Opening a database that has tables and any other version
fails before anything is written, with an error saying that the database is
from before the Fennel subset. Every `al` before the Fennel subset left the
version at 0. The error says how to port the database: export each program
with the older `al` that made it, rewrite the export in the Fennel-form
kinds, start it with the header line, and import it into a new database.

### CLI

- `al compile <entity-id>` prints Fennel source. It runs the seed, so it needs
  `fennel` on `PATH`.
- `al show <entity-id>` prints the read-only text in the `show` column above.
  It runs the show program, so it needs `fennel` on `PATH` too.
- `al export <entity-id>` prints an export file, and `al import FILE` loads
  one.
- `al tree <entity-id> [--depth N]` prints a subtree one node per line with
  each node's ID. `al path <entity-id>` prints the chain of ancestors from
  the root down to a node, and `al parents <entity-id>` lists where a node
  is a child.
- The editing commands change a tree in place and keep every ID:
  - `set-child` and `replace` change structure.
  - `insert-child` and `remove-child` add and remove children in any part
    of a node whose child count varies: list elements, call arguments, `if`
    children, bodies, `.` keys, operands within their count, and, with
    `--name`, `let` bindings and `table` entries.
  - `set-value` changes an `int`, `bool`, or `str` node's value.
  - `set-name` renames a `sym`, `local`, `var`, `for`, or `fn` node, and
    with no name makes a `fn` anonymous.
  - `set-op` changes an operator node's operator.
  - `set-params` sets a `fn`'s parameters.
  - `set-names` renames a `let`'s bindings or a `table`'s keys, or sets an
    `each`'s names.

  Positions are 1-based. A node with several parents changes under all of
  them. Each edit keeps the tree well formed. Changing a node's kind is a
  `replace` with a node from `insert-*` or `import`.
- `al insert-*` has one command per node kind, as the node-kinds table
  lists. `al --help` lists them all.
- A removed insert command, such as `insert-variable`, fails with exit code
  2 and names the command to use instead.
- `al eval` is removed.

### Flake

The dev shell provides `lua5_4` and `lua54Packages.fennel`, so Fennel runs on
Lua 5.4. nixpkgs has no top-level `fennel`.

## Testing

Each existing `eval` test became a compile test: compile the program, run it
through `fennel`, and assert on the module's value. Cases involving negative
division or division by zero change to Lua semantics.

The compile tests live in `al-bootstrap/tests/compile.rs` and go through the
seed, and `al-bootstrap/tests/show.rs` does the same for `al show`.
`al-bootstrap/tests/bootstrap.rs` checks the fixed point, that a stale seed
fails `just bootstrap` until `just reseed` runs, and that the in-binary runner
prints the seed for the compiler. `al-bootstrap/tests/programs.rs` checks that
each source is in the exact form `al export` prints, that the imported compiler
compiles to the seed, that the two programs bind the same shared helpers,
and that neither uses a removed kind. `al-bootstrap/tests/fennel_forms.rs`
checks the compiled and shown text of a tree that covers every kind, and that
every example's shown text gives the example's value.
`al-cli/tests/edit_programs.rs` runs the documented edit procedure on a copy:
import, edit, export, `reseed`, and `bootstrap`. Import and the editing
commands have their own tests in `al-lib/src` and `al-cli/tests/edit.rs`.
`al-cli/tests/fennel.rs` builds programs from the node kinds with the insert
commands, runs their compiled and shown text, and checks that the macro forms
are refused. `al-cli/tests/old_formats.rs` checks that an export file and a
database from before the Fennel subset are refused.

## Seed

Stage 0 is `al-bootstrap/seed.fnl`, a file in the repository, so no other
compiler is needed to build the first stage.

`just reseed` compiles the compiler with the seed, then with each result,
until a compiler compiles itself to itself, and writes that file to
`al-bootstrap/seed.fnl` under a generated-file header. It then compiles the
show program with the new seed into `al-bootstrap/show.fnl`, which `just
bootstrap` also checks. It gives up after five
rounds, because a seed one change behind needs three. After any change to the
compiler, run `just reseed` and commit the new seed with the change.
`just bootstrap` fails with a "stale" message when you forget.

A compiler change the old seed can't compile, such as one using a new node kind
in the compiler's own source, can't be reseeded in one step, because the old
seed's output fails to load. There is no fallback compiler. Instead, land such
a change in two steps: teach the compiler the feature without using it in its
own source and run `just reseed`; then use the feature and run `just reseed`
again. `just reseed path/to/compiler.fnl` starts from another compiler.

`al compile` pipes one Fennel program to `fennel -` on stdin: the embedded
seed, bound to `compile`, applied to the exported tree. Stdin avoids temp
files, avoids resolving paths against the working directory, and avoids
Linux's 128 KB per-argument limit that `--eval` would hit on a large tree.

## What came next

Functions, let bindings, strings, and lists landed as separate features, and
the self-hosted compiler followed. The compiler and the show program then moved
out of Rust builder code into export files, with `import` and the editing
commands to change them. The README's Bootstrap section describes how they are
built and checked.

Al then became a subset of Fennel without macros. Fennel's special forms
replaced Al's own node kinds, and the Al-only semantics went with them: the
`al-` name prefix, the `let` whose names all saw each other, `++`, `==`, and
the string operations. The compiler and the show program were rewritten in
the subset. The commits of that change record why, and the
[Contracts](#contracts) above describe the result.
