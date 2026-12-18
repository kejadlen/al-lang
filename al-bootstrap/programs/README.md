# Al programs

The Al programs that Al's tools run. Each file is the program's source, in
the form `al export` prints: one Fennel table literal per node, one node
per line and no indentation, which `al import` loads into a database.

- `compiler.al.fnl` is the compiler. `../seed.fnl` is this program compiled
  by itself, and `al compile` runs it.
- `show.al.fnl` is the show program. `../show.fnl` is this program compiled
  by the seed, and `al show` runs it.

`just bootstrap` imports both files into a fresh database, exports them, and
checks that the seed and `show.fnl` are what they compile to. Both generated
files are checked in, so edit a program, then regenerate them with
`just reseed`.

The only comments in the files are the ones `al export` generates: `; NAME`
before each value of a let, and `; in` before its body. Hand-written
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

To change the compiler's name prefix from `al-` to `al_`:

```sh
R=${AL_REPO:-$(git rev-parse --show-toplevel)}
cargo build --manifest-path "$R/Cargo.toml"

R=${AL_REPO:-$(git rev-parse --show-toplevel)}
rm -f "$R/target/edit.db"
"$R/target/debug/al" --db "$R/target/edit.db" import "$R/al-bootstrap/programs/compiler.al.fnl" | tee "$R/target/edit.root"
#  prints the root ID, and keeps it in target/edit.root

R=${AL_REPO:-$(git rev-parse --show-toplevel)}
"$R/target/debug/al" --db "$R/target/edit.db" tree "$(cat "$R/target/edit.root")" | grep -F '"al-"'
#  prints the node's line, which starts with its ID

R=${AL_REPO:-$(git rev-parse --show-toplevel)}
ID=$("$R/target/debug/al" --db "$R/target/edit.db" tree "$(cat "$R/target/edit.root")" | grep -F '"al-"' | awk '{print $1}')
"$R/target/debug/al" --db "$R/target/edit.db" set-value "$ID" al_

R=${AL_REPO:-$(git rev-parse --show-toplevel)}
"$R/target/debug/al" --db "$R/target/edit.db" export "$(cat "$R/target/edit.root")" > "$R/al-bootstrap/programs/compiler.al.fnl"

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
  named `fennel-fn` or a `local`, placed before the forms that use it.
- A subtree swapped for another: `set-child PARENT POSITION CHILD` or
  `replace OLD NEW`. Build the new subtree first with the `insert-*`
  commands, or write it in export form and load it with `al import FILE`
  (`-` reads stdin). This is also how to change a node's kind or rewrite a
  whole function.

`al help <command>` describes each one.

The last two blocks regenerate and check:

1. `just reseed` compiles the changed compiler until it reaches a fixed
   point, then runs the examples in `../examples.fnl` with it, and only then
   writes `../seed.fnl`. It then compiles the show program with the new seed
   into `../show.fnl`. If the seed can't compile the change, see "When the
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
   examples: reseed2.fnl compiles 1 of the 19 examples wrong:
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

Commit the source with the regenerated `seed.fnl` and `show.fnl`.
`al-cli/tests/edit_programs.rs` runs this procedure on a copy.

## How the programs are written

Both programs are written in the Fennel-form kinds and the kinds both
families share, with none of Al's original kinds (a test checks), so
`al show` prints each as the Fennel it compiles to. Each is one top-level
`do`: a definition per form, `(fn name [params] ...)` or `(local name
value)`, and the program's function as the last expression. A named
`fennel-fn` binds its name for the forms after it, as Fennel's `fn` does.
The node functions and their helpers call each other, so the node
function is declared first with `(var compile-node nil)` (or `show-node`)
and set with `(set compile-node (fn [node] ...))` once the helpers it calls
are defined. They use Lua's library by name: `table.concat`,
`table.insert`, `ipairs`, `tostring`, and `string.gsub`.

## The compiler

The program's value is its `compile-node` function. Given a tree in the
shape `al export` prints, it returns Fennel source for the tree. Al's
original kinds put the `al-` prefix on every name, so no Al name can
capture a local of the Fennel they emit (the `r`, `_`, and `v` of a list
concat, or the `s`, `r`, and `c` of `string->fennel`). An int compiles to
its digits, except the smallest integer, which compiles to
`(- -9223372036854775807 1)` as export writes it, because Lua reads
`-9223372036854775808` as a float. `/` compiles to `//`, `==` to `=`, and
`!=` to `not=`. A let compiles to `(do (var al-a nil) ... (set al-a value)
... body)`, so every name is in scope in every value, which makes every let
recursive. The `string->fennel` string operation compiles to an inline
function that escapes a string as `al_lib::strings::fennel_string` does.

The Fennel-form kinds compile to the Fennel form each one names, with
Fennel's semantics, and their symbols and names as written, with no
prefix, so `tostring` and `table.insert` reach Lua's library. `fennel-fn`
compiles to `(fn name [params] body...)`, without the name when it has
none, `fennel-let` to `(let [name value ...] body...)`, `fennel-var` to
`(var name value)`, `local`, `each`, and `for` to their forms (`for`
always with its step), and a `table` to `{"key" value ...}`, its keys
quoted as `string->fennel` quotes them. `nil` is `nil`, a `sym` its name,
and the rest (`do`, `set`, `.`, and the operators) are `(kind
children...)`. The shared kinds compile as before. Nothing the compiler
emits for these kinds binds a name, so a user symbol can't be captured. A
tree that mixes the two families gets prefixed names from the old kinds
and bare ones from the new, so names don't cross from one family to the
other.

An unknown `:kind`, or an unknown `:strop` operator, compiles to a call to
`unknown-node-kind`, a symbol that no Al name compiles to and Fennel doesn't
define, so loading the output fails with Fennel's "unknown identifier"
error naming it. Al has no way to raise an error itself.

Its definitions, after the shared helpers: `fennel-name` and `fennel-op`
spell an old-kind name and operator in Fennel, `unknown` emits the call
above, `compile-child` compiles a node's ith child, `spaced` compiles every
child and joins them with spaces, `spaced-from` does the same from the ith
child on, `bindings` compiles the `name value` pairs of a let or a table,
`compile-fennel-fn`, `compile-fennel-let`, `compile-table`, `compile-let`,
and `compile-strop` handle those kinds, and `compile-node` dispatches on
`:kind`. The dispatch is one multi-branch if, with one condition and
branch per kind: the shared and Fennel-form kinds first, then Al's
original kinds, then `unknown` as the else. The kinds that compile to
`(kind children...)` share one arm, which looks the kind up in
`plain-forms`. Adding a kind is two `insert-child`s on that if, a condition
and its branch.

## The show program

The program's value is its `show-node` function. Given a tree in the shape
`al export` prints, it returns read-only, Lisp-style text for humans:
`(+ 1 2)`, `(if c t e)`, `(fn [n] body)`, `(let [name value ...] body)`, a
variable as its bare name, a call as `(callee args...)`, a string as its
quoted text, a string operation as `(.. a b)`, a list as `[a b]`, and the
list kinds as `(. list i)`, `(# list)`, `(++ a b)`, and `(. table :name)`.
List concat is `++` so it never reads as string concat `..`. Names and
operators print as stored, without the compiler's `al-` prefix or Fennel
spellings.

The Fennel-form kinds show as the Fennel they compile to, so `al show`
prints a program in them as Fennel that runs to the same value; the only
difference is that `length` shows as `(# x)`, which Fennel also reads. An
int shows as its digits, except the smallest, which shows as
`(- -9223372036854775807 1)` as the compiler emits it.

An unknown `:kind` shows as `(unknown-node-kind "kind")`, the same text the
compiler emits for one, in place of that node, and the rest of the tree
shows as usual. `al show` can't reach this case: it exports from the store,
and export fails on a node it can't read before the show program runs.

Its definitions, after the shared helpers: `show-child` shows a node's ith
child, `spaced` shows every child and joins them with spaces, `spaced-from`
does the same from the ith child on, `bindings` shows the `name value`
pairs of a let or a table, `show-fennel-fn`, `show-fennel-let`,
`show-table`, and `show-let` handle those kinds, and `show-node`
dispatches on `:kind`, laid out as the compiler's dispatch is.

## The shared helpers

Al has no library, so each program defines the same four things first in
its top-level `do`:

- `(map f xs)` is `f` applied to each element of `xs`.
- `(string->fennel s)` is `s` as a Fennel string literal, escaped as
  `al_lib::strings::fennel_string` does: `\"`, `\\`, and `\n`, and any
  other control character as a three-digit decimal escape.
- `plain-forms` is a table whose keys are the kinds that both programs
  print as `(kind children...)`.
- `(as-written name)` is `name`, for `bindings` to print a let's names
  unquoted.

A test checks that the two programs define them identically, so change both
when you change one.
