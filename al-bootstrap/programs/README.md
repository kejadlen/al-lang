# Al programs

The Al programs that Al's tools run. Each file is the program's source, in
the form `al export` prints: one Fennel table literal per node, one node per
line and no indentation, which `al import` loads into a database.

- `compiler.al.fnl` is the compiler. `../seed.fnl` is this program compiled
  by itself, and `al compile` runs it.
- `show.al.fnl` is the show program. `../show.fnl` is this program compiled
  by the seed, and `al show` runs it.
- `check.al.fnl` is the checker. `../check.fnl` is this program compiled by
  the seed, and `al import` and the insert commands run it.
- `export.al.fnl` is the export program. `../export.fnl` is this program
  compiled by the seed, and `al export` runs it.
- `outline.al.fnl` is the outline program. `../outline.fnl` is this program
  compiled by the seed, and `al tree` and `al path` run it.
- `edit.al.fnl` is the edit program. `../edit.fnl` is this program compiled
  by the seed, and the `al` edit commands run it.
- `store.al.fnl` is the store: it opens a database with `lsqlite3`, loads
  trees, parents, and chains from it, and inserts trees into it. `../store.fnl` is this program
  compiled by the seed.
- `cli.al.fnl` is the CLI, the `al` command. `../cli.fnl` is this program
  compiled by the seed, and `bin/al` runs it.

The compiler, the show program, the export program, and the outline program
get their tree from the store as a loaded tree:
the node tables this format describes, with each node's entity ID as `:id`
(see the [export and outline design](../../docs/plans/2026-12-20-export-outline-design.md)).

`just bootstrap` imports the files into a fresh database, exports them, and
checks that the seed and the other programs' Fennel are what they compile
to, and that the checker accepts every program. The generated files are
checked in, so edit a program, then regenerate them with `just reseed`.

The only comments in the files are the ones `al export` generates:
`; NAME` before each value of a let, `; in` before its body, and the key,
such as `; "do"`, before each value of a table. Hand-written
comments aren't kept, because an edit ends by exporting over the file, which
replaces them. What would be comments is here instead.
Keep each file exactly as `al export` prints it: a test imports and exports
each one and fails if the text changes, so that an edit's diff shows only
the edit.

## Editing a program

Edit a program in the store with the `al` editing commands, not by hand,
then export it back over its file. Each command changes nodes in place, so
the program's root ID stays the same through any number of edits.

Every block below is a whole command: paste it into any shell, started from
any directory. Each block's first line finds the repository, so nothing
carries over from one block to the next, and there is no shell function or
`cd` to redo. From inside the repository it asks git. From anywhere else,
set `AL_REPO` to the repository's absolute path first. The blocks use the
default `target` directory, so leave `CARGO_TARGET_DIR` unset.

To make the compiler print the `length` kind as `(# x)`, as the show program
prints it, instead of `(length x)`:

```sh
R=${AL_REPO:-$(git rev-parse --show-toplevel)}
cargo build --manifest-path "$R/Cargo.toml"

R=${AL_REPO:-$(git rev-parse --show-toplevel)}
rm -f "$R/target/edit.db"
"$R/bin/al" --db "$R/target/edit.db" import "$R/al-bootstrap/programs/compiler.al.fnl" | tee "$R/target/edit.root"
#  prints the root ID, and keeps it in target/edit.root

R=${AL_REPO:-$(git rev-parse --show-toplevel)}
"$R/bin/al" --db "$R/target/edit.db" tree "$(cat "$R/target/edit.root")" | grep -F '"(length "'
#  prints the node's line, which starts with its ID

R=${AL_REPO:-$(git rev-parse --show-toplevel)}
ID=$("$R/bin/al" --db "$R/target/edit.db" tree "$(cat "$R/target/edit.root")" | grep -F '"(length "' | awk '{print $1}')
"$R/bin/al" --db "$R/target/edit.db" set-value "$ID" '(# '

R=${AL_REPO:-$(git rev-parse --show-toplevel)}
"$R/bin/al" --db "$R/target/edit.db" export "$(cat "$R/target/edit.root")" > "$R/al-bootstrap/programs/compiler.al.fnl"

R=${AL_REPO:-$(git rev-parse --show-toplevel)}
just --justfile "$R/justfile" --working-directory "$R" reseed

R=${AL_REPO:-$(git rev-parse --show-toplevel)}
just --justfile "$R/justfile" --working-directory "$R" bootstrap
```

Keep `target/edit.db` and `target/edit.root` from the `import` until the
`export`. The blocks hard-code no IDs, because any change that adds or
removes a node shifts them: the root ID comes from the import, and the node's
ID from `tree | grep` on its text. The `grep` must match one line, so make
its pattern specific; if it matches several, pick the right line by hand and
use its ID.

IDs come from `al tree`, which prints one node per line: its ID, its
1-based position in its parent, the name a let binds to it, and its kind and
fields. They are only valid in the database you imported into, so look them
up again after a fresh import.
`al tree ID --depth N` prints the top of a large subtree, and `al parents
ID` shows where a node is used.

To replace a node with `set-child` you also need its parent and position.
Find the node's ID with `tree | grep`, then run `al path ID`: it prints the
chain of ancestors from the root down to the node, in `al tree` format. The
node's line gives the POSITION, and the ID on the line above it is the
PARENT, so `set-child PARENT POSITION CHILD` needs no other lookup.

Pick the command by what the change is:

- A value, name, operator, or parameter list: `set-value`, `set-name`,
  `set-op`, `set-params`, or `set-names` (a let's names, all at once).
- A child of a list, a call, a body, an if, or a let's bindings added or
  removed: `insert-child` and `remove-child`. A new top-level helper is one
  `insert-child DO POSITION CHILD` on the program's root `do`, with CHILD a
  named `fn` or a `local`, placed before the forms that use it.
- A subtree swapped for another: `set-child PARENT POSITION CHILD` or
  `replace OLD NEW`. Build the new subtree first with the `insert-*`
  commands, or write it in export form, and
  load it with `al import FILE` (`-` reads stdin). This is also how to
  change a node's kind or rewrite a whole function.

Quote a name with `>` or `<` in it, such as `'string->fennel'`. The shell
reads an unquoted `>` as a redirect, so `al set-name 30 string->fennel`
names the node `string-` and writes a file called `fennel`.

`al help <command>` describes each one.

The last two blocks regenerate and check:

1. `just reseed` compiles the changed compiler until it reaches a fixed
   point, then runs the examples in `../examples.fnl` with it, and only then
   writes `../seed.fnl`. It then compiles the show program and the checker
   with the new seed into `../show.fnl` and `../check.fnl`. If the seed can't compile the change, see "When the
   seed can't compile the compiler" in `../bootstrap.sh`.
2. `just bootstrap` checks the result from a fresh database, and runs the
   examples again.

   The examples are programs with values worked out by hand. A fixed point
   only shows that the compiler compiles itself to itself, so the examples
   are the outside check that it compiles programs right. When one gives the
   wrong value, reseed writes nothing, and the failure names each wrong
   example with its expected value, its actual value, and the Fennel it
   compiled to:

   ```text
   examples: reseed2.fnl compiles 1 of the 26 examples wrong:
     smallest integer: expected "-9223372036854775808", got "-9.2233720368548e+18"
       compiled to: ...
   ```

   Then either the change is wrong, or the old seed compiled it wrong and
   the mistake carried over to the fixed point. For the second case, see
   "When the seed can't compile the compiler" in `../bootstrap.sh`.

   A change that adds a compiler feature needs a new example in
   `../examples.fnl`, because the examples catch only what they exercise.
3. `just test`, from the repository root. A change to what the compiler or the show program prints
   also changes the exact text that `../tests/compile.rs`,
   `../tests/show.rs`, and `../tests/fennel_forms.rs` expect.

Commit the source with the regenerated `seed.fnl`, `show.fnl`, and `check.fnl`.
`al-cli/tests/edit_programs.rs` runs this procedure on a copy.

## How the programs are written

`al show` prints each program as the Fennel it compiles to. Each is one
top-level `do`: a definition per form, `(fn name [params] ...)` or
`(local name value)`, and the program's function as the last expression. A
named `fn` binds its name for the forms after it, as Fennel's `fn`
does. The node functions and their helpers call each other, so the node
function is declared first with `(var compile-node nil)` (or `show-node`, or `check-node`)
and set with `(set compile-node (fn [node] ...))` once the helpers it calls
are defined. They use Lua's library by name, such as `table.concat`,
`table.insert`, `ipairs`, `tostring`, and `string.gsub`.

## The compiler

The program's value is its `compile-node` function. Given a tree in the
shape `al export` prints, it returns Fennel source for the tree. Each kind
compiles to the Fennel form it names, with Fennel's semantics, and its
symbols and names as written, so `tostring` and `table.insert` reach Lua's
library. `fn` compiles to `(fn name [params] body...)`, without the
name when it has none, `let` to `(let [name value ...] body...)`,
`var` to `(var name value)`, `local`, `each`, and `for` to their
forms (`for` always with its step), a `table` to `{"key" value ...}`, its
keys quoted as `string->fennel` quotes them, `length` to `(length x)`, a
`list` to `[a b]`, and a `call` to `(callee args...)`. `nil` is `nil`, a
`sym` its name, a `bool` `true` or `false`, a `str` its text quoted by
`string->fennel`, and the rest (`do`, `set`, `.`, and the operators) are
`(kind children...)`. An int compiles to its digits, except the smallest
integer, which compiles to `(- -9223372036854775807 1)` as export writes
it, because Lua reads `-9223372036854775808` as a float. Nothing the
compiler emits binds a name, so a user symbol can't be captured.

An unknown `:kind` compiles to a call to `unknown-node-kind`, a symbol that
Fennel doesn't define, so loading the output fails with Fennel's "unknown
identifier" error naming it. Al has no way to raise an error itself.

Its definitions, after the shared helpers: `unknown` emits the call above,
`compile-child` compiles a node's ith child, `spaced` compiles every child
and joins them with spaces, `spaced-from` does the same from the ith child
on, `bindings` compiles the `name value` pairs of a let or a table,
`compile-fn`, `compile-let`, and `compile-table` handle those
kinds, and `compile-node` dispatches on `:kind`. The dispatch is one
multi-branch if, with one condition and branch per kind, and `unknown` as
the else. The kinds that compile to `(kind children...)` share one arm,
which looks the kind up in `plain-forms`. Adding a kind is two
`insert-child`s on that if, a condition and its branch.

## The show program

The program's value is its `show-node` function. Given a tree in the shape
`al export` prints, it returns the tree as Fennel for humans to read. Each
kind shows as the Fennel it compiles to, so `al show` prints a program as
Fennel that runs to the same value. The only difference is that `length`
shows as `(# x)`, which Fennel also reads. The smallest int shows as
`(- -9223372036854775807 1)`, as the compiler emits it.

An unknown `:kind` shows as `(unknown-node-kind "kind")`, the same text the
compiler emits for one, in place of that node, and the rest of the tree
shows as usual.

Its definitions, after the shared helpers: `show-child` shows a node's ith
child, `spaced` shows every child and joins them with spaces, `spaced-from`
does the same from the ith child on, `bindings` shows the `name value`
pairs of a let or a table, `show-fn`, `show-let`, and
`show-table` handle those kinds, and `show-node` dispatches on `:kind`,
laid out as the compiler's dispatch is.

## The checker

The program's value is a function of one tree, in the shape `al export`
prints, that returns `""` when the tree is valid. Given `true` as a second
argument, it checks the root alone, its children needing only a `:kind`,
and returns the message with no path; the insert commands use this. Otherwise it returns the
first error: a message, a newline, and the path from the root to the node,
one line per node as `al path` prints them without IDs. It checks a node's
own fields and child count before its children, and the children in order,
so every ancestor on the path has passed and its fields can be shown. The
rules and their messages are in the
[checker design](../../docs/plans/2026-12-20-checker-design.md#the-checker).

Fennel reads `[]` and `{}` as the same empty table, so `sequence?` calls a
table a sequence when its keys are exactly 1 to n. `al import` has already
refused duplicate keys, which a Lua table can't hold.

Its definitions: `quote-string` (the shared `string->fennel` under another
name), the tables of macro forms, special forms, literals, operator
arities, and known kinds, then `describe` for a value in a message, the
symbol checks (`well-formed?`, `classify`, `reference-error`,
`binding-error`), the field checks (`string-field`, `value-field`,
`sequence-field`, `sequence-items`, `fields-error`, `children-error`,
`unknown-field`), the child counts (`count-error` with `at-least`,
`exactly`, and `operands`), `target-error` for a `set`, `own-error`,
which runs them in order, the path lines (`detail`, `label-in`, `fail`),
and `check-node`, which walks the tree. The path is a stack that
`check-node` pushes an ancestor's line onto before its children and pops
after.

## The export program

The program's value is a function of a loaded tree that returns its export
text, with no trailing newline: the layout above, which `al export` prints.
`head` writes a node's line, or for a node with children the start of it,
`labels-of` gives the comment before each child of a let or a table, and
`write-node` walks the tree into a buffer. It ignores `:id`.

## The outline program

The program's value is a function of a request. `{:tree TREE :max-depth
N}` gives `al tree`'s outline: a line per node, its ID right-aligned, then
the node indented two spaces per level after its label in its parent
(`label-in`, as the checker labels a path), then its kind and fields
(`line-text`), with `...` after a node at the depth limit whose children
are left out. The chains `Database::chains` returns give `al path`'s chains
of ancestors in the same lines, each headed `path N of M` when there are
several. `render` lines up the IDs.

## The edit program

The program's value is a function of a request, such as `{:command
"set-child" :node NODE :position 2 :child REF}`, that returns `{:node
NODE}`, the node as the edit leaves it, or `{:error MESSAGE}`. NODE is a
node as `store.node` gives it, with its children as refs, `{:id ID :kind
KIND}`. It refuses only what is wrong with the command: a kind the command
doesn't work on, a position the node doesn't have, a missing or extra
`--name`, a value that doesn't parse, or a name count that doesn't match.
The CLI checks the node it returns with the checker's one-node mode, so a
child count, a name, or a `set` target reads as it does for the inserts.
`runs` gives the stretches of a node's children whose length can change,
which `insert-child` and `remove-child` place positions in. The request's
`:command` picks `set-child`, `insert-child`, `remove-child`, `replace`,
`set-value`, `set-name`, `set-op`, `set-params`, or `set-names`.

## The store and the CLI

These two do I/O and the others don't: the store calls SQLite through
`lsqlite3`, and the CLI reads the command line, writes output, and runs
`al-rust`, all through Lua's library by name. The CLI `require`s the other
programs, which Fennel finds on the path that `bin/al` gives it.

The store's value is a table of functions: `open` connects to a database
file and creates the tables it lacks, and `load`, `parents`, and `chains`
read it, as `al-lib` does, with the same error messages. `load` builds the
tree from rows, so it has no depth limit. `refs` gives the kinds of stored
entities, for a new node's children, and `insert` writes a checked tree in
one transaction, children first, reusing any node that has an `:id`.
`node` gives a node with its children as refs, for the edit program,
`within?` says whether a node is in another's subtree, and `update`
rewrites nodes in place in one transaction.

The CLI's value is a function of the command line that returns the exit
code. It runs `export`, `tree`, `path`, `parents`, `compile`, `show`,
`import`, the `insert-*` commands, and the edit commands, and hands
`--help` and a command line it can't parse to `al-rust` with the same
arguments, so clap reports usage errors. `import` reads its file with `fennel.parser` and
`plain` turns the forms into data; each insert command builds its node with
`refs` as the children and checks it with the checker's one-node mode.
Each edit command runs the edit program on `store.node`, refuses a child
that would contain its new parent, checks the result, and writes it with
`update`.

## The shared helpers

Al has no library, so a program copies what it shares with another. The
compiler and the show program define the same four things first in their
top-level `do`:

- `(map f xs)` is `f` applied to each element of `xs`.
- `(string->fennel s)` is `s` as a Fennel string literal, escaped as
  `al_lib::strings::fennel_string` does: `\"`, `\\`, and `\n`, and any
  other control character as a three-digit decimal escape.
- `plain-forms` is a table whose keys are the kinds that both programs
  print as `(kind children...)`.
- `(as-written name)` is `name`, for `bindings` to print a let's names
  unquoted.

`string->fennel` is also in the checker, the export program, the outline
program, and the edit program; `label-in` is in the checker and the outline
program; and `leaf?` is in the checker and the export program. A test
checks that every copy is the same, so change them all when you change one.
