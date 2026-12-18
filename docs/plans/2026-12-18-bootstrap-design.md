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
al import al-bootstrap/programs/compiler.al.fnl                # prints the root ID
al export <compiler-id> > compiler.fnl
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
section is the reference for the node kinds that exist now.

### Names

A name identifies a function parameter, a `let` binding, a variable, or a
field key. A name is lowercase letters and digits in words joined by single
hyphens, starting with a letter: `n`, `compile-node`, `step2`. The words `fn`,
`let`, `if`, `true`, and `false` are reserved. The store rejects any other
string when you insert a node.

Compiled Fennel prefixes every name with `al-`, so `n` becomes `al-n`. A
variable that no enclosing `fn` or `let` binds compiles to an unknown `al-`
identifier, which Fennel rejects when it loads the output.

### Node kinds

The following table lists every node kind with its `show` form, its Fennel
output, and the `al` command that inserts it. In the `compile` column, `a`,
`b`, and the other letters stand for already compiled operands.

| Kind      | `show`                  | `compile`                                        | Insert command            |
|-----------|-------------------------|--------------------------------------------------|---------------------------|
| `int`     | `42`                    | `42`                                             | `insert-literal`          |
| `bool`    | `true`                  | `true`                                           | `insert-bool`             |
| `op`      | `(+ a b)`               | `(+ a b)`, with the operator mapping below       | `insert-operation`        |
| `if`      | `(if c t e)`            | `(if c t e)`                                     | `insert-if`               |
| `fn`      | `(fn [p ...] body)`     | `(fn [al-p ...] body)`                           | `insert-function`         |
| `var`     | `n`                     | `al-n`                                           | `insert-variable`         |
| `call`    | `(f x ...)`             | `(f x ...)`                                      | `insert-call`             |
| `let`     | `(let [n v ...] body)`  | `(do (var al-n nil) ... (set al-n v) ... body)`  | `insert-let`              |
| `str`     | `"text"`                | a Fennel string literal                          | `insert-string`           |
| `strop`   | `(.. a b)`              | see [String operations](#string-operations)      | `insert-string-operation` |
| `list`    | `[a b]`                 | `[a b]`                                          | `insert-list`             |
| `index`   | `(. l i)`               | `(. l i)`                                        | `insert-index`            |
| `length`  | `(# l)`                 | `(length l)`                                     | `insert-length`           |
| `concat`  | `(++ a b)`              | a `let` that copies both lists into a new list   | `insert-concat`           |
| `field`   | `(. t :key)`            | `(. t "key")`                                    | `insert-field`            |

Operators map as follows:

| Al                  | Fennel              |
|---------------------|---------------------|
| `+ - * < > <= >=`   | unchanged           |
| `/`                 | `//`                |
| `==`                | `=`                 |
| `!=`                | `not=`              |

Al adopts Lua 5.4's integer semantics: floor division (`-7 / 2` is `-4`),
wrapping overflow, and a Lua error on division by zero. Al is dynamically
typed, and no operation checks its operand types.

#### Functions and calls

`fn` takes parameter names and one body. A `call` has any expression as its
callee, followed by the arguments, so functions are values.

#### Let

`let` binds one or more names. Every `let` is recursive: all of its names are
in scope in every value and in the body, and the values are evaluated in order.
A value that uses a name bound later in the same `let`, outside a `fn` body,
sees `nil`. A value cannot refer to an outer binding of the same name, because
the new binding shadows it inside the values too.

#### String operations

| Operation        | Operands | Result                                          | Fennel                 |
|------------------|----------|-------------------------------------------------|------------------------|
| `..`             | 2        | the first string followed by the second         | `(.. a b)`             |
| `int->string`    | 1        | an integer in decimal text                      | `(tostring n)`         |
| `string->fennel` | 1        | Fennel source for a string, quotes included     | an inline `gsub`       |

Equality on strings uses `==` and `!=`, which compare by content. Lua coerces
numbers in `..`, and `int->string` is Lua's `tostring`.

String literals escape backslash, double quote, and newline as `\\`, `\"`, and
`\n`. Every other ASCII control character becomes a three-digit decimal
escape such as `\009`. Non-ASCII text passes through as UTF-8.
`string->fennel` applies the same mapping at run time.

#### Lists and fields

Lists compile to Fennel sequence tables, so an exported tree and an Al list are
the same kind of value. Indexes start at 1. An index of 0 or past the end gives
`nil`. `concat` returns a new list and never modifies its operands; appending
one element is a `concat` with a one-element list. `field` reads a string key
from a table, and a missing key gives `nil`. The key is a name, so it covers
every key of the export format: `kind`, `op`, `value`, `name`, `params`,
`names`, and `children`.

### `al_bootstrap::compile::compile(db, entity_id) -> Result<String>`

Exports the subtree and runs the seed on it under `fennel`, which must be on
`PATH`. Returns a Fennel expression for the subtree, as the node-kinds table
lists. Loaded with `fennel`, the expression's value is the value of the root
node. It lives in `al-bootstrap`, not `al-lib`, so that the dependency graph
is `al-cli` to `al-bootstrap` to `al-lib`, and `al-lib` never depends on a file
that tooling built on `al-lib` generates.

### `export(entity_id: i64) -> Result<String>`

Returns the subtree as a Fennel table literal. This format is the input
contract of the self-hosted compiler and of the show program. Every node is a table with a `:kind`.
Children are positional, in the store's order, in `:children`. Leaves have no
`:children`.

The following table gives each kind's extra field and its children:

| `:kind`   | Extra field                                           | `:children`                                 |
|-----------|-------------------------------------------------------|---------------------------------------------|
| `:int`    | `:value`, an integer                                  | none                                        |
| `:bool`   | `:value`, `true` or `false`                           | none                                        |
| `:str`    | `:value`, a string                                    | none                                        |
| `:var`    | `:name`, a string                                     | none                                        |
| `:op`     | `:op`, such as `"+"`                                  | the operands                                |
| `:if`     | none                                                  | condition, then, else                       |
| `:fn`     | `:params`, a sequence of name strings                 | the body, as the only child                 |
| `:call`   | none                                                  | the callee, then the arguments              |
| `:let`    | `:names`, a sequence of name strings                  | one value per name, in order, then the body |
| `:strop`  | `:op`: `".."`, `"int->string"`, or `"string->fennel"` | the operands                                |
| `:list`   | none                                                  | the elements                                |
| `:index`  | none                                                  | the list, then the 1-based index            |
| `:length` | none                                                  | the list                                    |
| `:concat` | none                                                  | the left list, then the right list          |
| `:field`  | `:name`, the key as a string                          | the table, as the only child                |

The smallest integer, -9223372036854775808, is written as
`(- -9223372036854775807 1)`, because Lua reads the literal as a float before
negating it. `import` accepts exactly that list as the smallest integer.

Names are quoted strings and need no escaping, because the name grammar
excludes characters that need it. String values use the escaping above.
For example, `(let [double (fn [n] (* n 2))] (double 21))` exports as:

```fennel
{:kind :let :names ["double"] :children [
; double
{:kind :fn :params ["n"] :children [
{:kind :op :op "*" :children [
{:kind :var :name "n"}
{:kind :int :value 2}
]}
]}
; in
{:kind :call :children [
{:kind :var :name "double"}
{:kind :int :value 21}
]}
]}
```

The layout keeps the diff of an edit to the nodes the edit touched. No
line's text depends on where its node sits in the tree, so nothing is
indented. Each line is one of:

- A leaf, such as `{:kind :int :value 2}`.
- A node's head, ending in `:children [`, or the whole node when it has no
  children, ending in `:children []}`.
- `]}`, which closes one node.
- A comment before each child of a `:let`: `; NAME` before each value and
  `; in` before the body. Without indentation, these show where each binding
  starts. `import` ignores comments.

So wrapping a node in a new one only adds the new node's lines, removing a
wrapper only removes its lines, and changing a field changes only its node's
head line or leaf line. The price is that nesting is visible only through
brackets. `al tree` and `al show` print the indented views. A line diff can
still slide an added line past an identical neighbor, such as another `]}`,
but every hunk of a wrap adds lines and removes none.

### `import`

`al import FILE` reads an `al export` literal (`-` reads stdin), inserts a new
node for every occurrence, and prints the root's entity ID. A tree that shared
nodes comes back as an equivalent tree with more entities, and its export is
identical. A small Rust reader parses the literal, not `fennel`, so import
needs no `fennel` on `PATH` and reports errors with a line and column. The
whole tree is checked before the first insert, so a bad file leaves the store
unchanged.

### CLI

- `al compile <entity-id>` prints Fennel source. It runs the seed, so it needs
  `fennel` on `PATH`.
- `al show <entity-id>` prints the read-only text in the `show` column above.
  It runs the show program, so it needs `fennel` on `PATH` too.
- `al export <entity-id>` prints the table literal, and `al import FILE` loads
  one.
- `al tree <entity-id> [--depth N]` prints a subtree one node per line with
  each node's ID, and `al parents <entity-id>` lists where a node is a child.
- The editing commands change a tree in place and keep every ID: `set-child`
  and `replace` for structure, `insert-child` and `remove-child` for the kinds
  whose child count varies, and `set-value`, `set-name`, `set-op`,
  `set-params`, and `set-names` for fields. Positions are 1-based. A node with
  several parents changes under all of them. Each edit keeps the tree well
  formed. Changing a node's kind is a `replace` with a node from `insert-*` or
  `import`.
- `al eval` is removed.
- `al insert-*` has one command per node kind; `al --help` lists them.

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
compiles to the seed, and that the two programs bind the same shared helpers.
`al-cli/tests/edit_programs.rs` runs the documented edit procedure on a copy:
import, edit, export, `reseed`, and `bootstrap`. Import and the editing
commands have their own tests in `al-lib/src` and `al-cli/tests/edit.rs`.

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
