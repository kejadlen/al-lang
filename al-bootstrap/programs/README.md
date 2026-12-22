# Al programs

The Al programs that Al's tools run. Each file is the program's source, in
the form `al export` prints: one Fennel table literal per node, laid out by
fnlfmt, which `al import` loads into a database.

- `compiler.al.fnl` is the compiler. `../seed.fnl` is this program compiled
  by itself, and `al compile` runs it.
- `shared.al.fnl` is the shared program, the helpers other programs use.
  `../shared.fnl` is this program compiled by the seed, and the programs
  that use it `require` it.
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
`; NAME` before each value of a let, `; in` before its body, `; else`
before the else branch of an if, and the key, such as `; "do"`, before
each value of a table. Hand-written
comments aren't kept, because an edit ends by exporting over the file, which
replaces them. What would be comments is here instead.
Keep each file exactly as `al export` prints it: a test imports and exports
each one and fails if the text changes, so that an edit's diff shows only
the edit and the lines fnlfmt lays out again around it.

## Editing a program

Edit a program in the store with the `al` editing commands, then export it
back over its file and regenerate the compiled Fennel with `just reseed`.
[docs/guide.md](../../docs/guide.md) shows how, step by step, and `al help
COMMAND` describes each command. `../tests/cli-programs.fnl` runs the
procedure on a copy.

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
`var` to `(var name value)`, `local`, `each`, `for`, and `while` to their
forms (`for` without its step when the step is the int 1), a `table` to
`{"key" value ...}`, its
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
identifier" error naming it.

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

Its definitions: `string->fennel` from the shared program, the tables of macro forms, special forms, literals, operator
arities, and known kinds, then `describe` for a value in a message, the
symbol checks (`well-formed?`, `classify`, `reference-error`,
`binding-error`), the field checks (`string-field`, `value-field`,
`sequence-field`, `sequence-items`, `fields-error`, `children-error`,
`unknown-field`), the child counts (`count-error` with `at-least`,
`exactly`, and `operands`), `target-error` for a `set`, `own-error`,
which runs them in order, the path lines (`detail`, the shared `label-in`, and `fail`),
and `check-node`, which walks the tree. The path is a stack that
`check-node` pushes an ancestor's line onto before its children and pops
after.

## The export program

The program's value is a function of a loaded tree that returns its export
text, with no trailing newline, one node per line and no indentation, which
`al export` lays out with fnlfmt before printing.
`head` writes a node's line, or for a node with children the start of it,
`labels-of` gives the comment before each child of a let or a table, and
`write-node` walks the tree into a buffer. It ignores `:id`.

## The outline program

The program's value is a function of a request. `{:tree TREE :max-depth
N}` gives `al tree`'s outline: a line per node, its ID right-aligned, then
the node indented two spaces per level after its label in its parent
(the shared `label-in`, as the checker labels a path), then its kind and fields
(`line-text`), with `...` after a node at the depth limit whose children
are left out. The chains `store.chains` returns give `al path`'s chains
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
`:command` picks `set-child`, `insert-child`, `remove-child`,
`swap-children`, `replace`,
`set-value`, `set-name`, `set-op`, `set-params`, or `set-names`.

## The store and the CLI

These two do I/O and the others don't: the store calls SQLite through
`lsqlite3`, and the CLI reads the command line, files, and its environment,
writes output, and runs `fnlfmt` on what `al show` and `al export` print,
all through Lua's library by name. The CLI `require`s the other
programs, which Fennel finds on the path that `bin/al` gives it.

The store's schema is a `nodes` table, a row per node with its kind and
its value or name, whose checks refuse what a node of the kind can't have,
and `children` and `names` tables for the ordered children and names (a
fn's params, a let's or each's names, a table's keys). The store's value is
a table of functions: `open` connects to a database file and creates the
tables it lacks, and `load`, `parents`, and `chains`
read it. `load` builds the
tree from rows, so it has no depth limit. `refs` gives the kinds of stored
entities, for a new node's children, and `insert` writes a checked tree in
one transaction, children first, reusing any node that has an `:id`.
`node` gives a node with its children as refs, for the edit program,
`within?` says whether a node is in another's subtree, and `update`
rewrites nodes in place in one transaction.

The CLI's value is a function of the command line that returns the exit
code. It runs `export`, `tree`, `path`, `parents`, `compile`, `show`,
`import`, the `insert-*` commands, and the edit commands. `groups` is the
table of commands, grouped as `al help` lists them: each entry's name,
summary, longer description, arguments and options with a type and a line
of help each, and the function that runs it. `parse` reads a command line
against an entry, and `top-help`, `command-help`, and `usage-error` print
from the same entries, so the help and the parser agree. `al __internal
skill` prints `docs/guide.md`, which it finds through `AL_ROOT`, set by
`bin/al`. `import` reads its file with `fennel.parser` and
`plain` turns the forms into data; each insert command builds its node with
`refs` as the children and checks it with the checker's one-node mode.
Each edit command runs the edit program on `store.node`, refuses a child
that would contain its new parent, checks the result, and writes it with
`update`.

## The shared helpers

The shared program's value is a table of the helpers that several programs
use:

- `(string->fennel s)` is `s` as a Fennel string literal, with `"`, `\`, a
  newline, and a tab escaped as `\"`, `\\`, `\n`, and `\t`, and any other
  control character as a three-digit decimal escape. The compiler, the show
  program, the checker, the export program, the outline program, and the
  edit program use it.
- `(label-in parent i)` is the label of a parent's ith child on a path
  line, such as `2 body: `. The checker and the outline program use it.

A program that uses one binds it in its top-level `do`, where its copy
was, with `(local shared (require "shared"))` and then `(local
string->fennel shared.string->fennel)`, so its calls read as before. The
checker accepts `require` as it accepts any call, and Fennel finds the
module when the program loads: on the path `bin/al` gives it, and in
`bootstrap.sh`, next to the compiled program that loads it. The
[shared helpers design](../../docs/plans/2026-12-22-shared-helpers-design.md)
says why the seed, too, loads `shared.fnl`, and how `just reseed` settles
the two.

A few helpers are still copied. The compiler and the show program define
the same things first in their top-level `do`: `(map f xs)`, `f` applied to
each element of `xs`, then the shared program and `string->fennel` bound
from it, then `plain-forms`, a table whose keys are the kinds that both
programs print as `(kind children...)`, and `(as-written name)`, which is
`name`, for `bindings` to print a let's names unquoted. `leaf?` is in the
checker and the export program. A test checks that every copy is the same,
so change them all when you change one.
