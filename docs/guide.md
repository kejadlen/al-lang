# Working with al

This guide shows how to find, change, and build Al programs with `al`, and
how to change one of the Al programs that make up `al` itself. An Al program
is a tree of nodes in a SQLite store, so you change it with commands, never
by editing text. `al help COMMAND` describes each command's arguments and
what it refuses; this guide says which one to reach for.

Run `al` as `bin/al` from the repository, or put `bin` on your `PATH`. Every
command takes `--db FILE` first; the file is created if it doesn't exist.

## Read a program

- `al show ID...` prints the subtree at each ID as Fennel. Read this first.
- `al tree ID` prints one node per line, each starting with its entity ID.
  Add `--depth N` to see only the top of a large subtree.
- `al count ID` prints how many nodes of each kind the subtree holds.
- `al export ID` prints the subtree in export form, the format `al import`
  reads and the files in `al-bootstrap/programs` are kept in.

## Find a node's ID

1. Run `al tree ROOT | grep PATTERN` on text the node's line has, such as
   `grep -F '"(length "'` for a string or `grep 'fn compile-node'` for a
   named function. The first field is the ID.
2. Make the pattern match one line. If it matches several, pick the right
   line by hand.
3. For `set-child`, run `al path ID`. The node's line gives the POSITION, and
   the ID on the line above it is the PARENT.
4. `al parents ID` shows every place a node is used. A node with several
   parents changes under all of them.

IDs belong to the database you imported into. Look them up again after a
fresh import, since any change that adds or removes a node shifts them, and
never hard-code one in a script.

## Change a node

Pick the command by what the change is:

- A value, name, operator, or parameter list: `set-value`, `set-name`,
  `set-op`, `set-params`, or `set-names` (a let's or each's names, or a
  table's keys, all at once).
- A child added or removed where the count varies, such as a list element,
  a call argument, a body expression, or a let binding: `insert-child` and
  `remove-child`. A new binding or table entry takes `--name`.
- Two children exchanged in place: `swap-children PARENT I J`.
- A subtree swapped for another: `set-child PARENT POSITION CHILD`, or
  `replace OLD NEW` to swap it everywhere it is used. This is also how to
  change a node's kind or rewrite a whole function: build the new subtree,
  then put it in place.

Each edit changes the node in place, so a program's root keeps its ID
through any number of edits, and `al export ROOT` prints the edited
program.

## Build a new subtree

- For a few nodes, use the `insert-*` commands, children first. Each prints
  the new node's ID, which the next command takes.
- For more, write the subtree in export form and load it with `al import
  FILE`, or `al import -` to read stdin. It prints the new root's ID.

An `al export` of a similar node is the quickest template for export form.

## Add a helper to a program

A program is one top-level `do`, so a new helper is one `insert-child DO
POSITION CHILD` on the root, with CHILD a named `fn` or a `local`. Put it
before the forms that use it, since a definition binds its name only for
the forms after it.

In al's own programs, a helper that several of them use lives in the shared
program, `al-bootstrap/programs/shared.al.fnl`, whose value is a table of
helpers. A program uses one by binding it, as the checker does:

```fennel
(local shared (require "shared"))
(local string->fennel shared.string->fennel)
```

To share another helper, add its `fn` to the shared program, add it to the
shared program's table, and replace each copy with a `local` like the one
above.

## Change one of al's own programs

The programs in `al-bootstrap/programs` are kept as export files. Import
one, edit it in the store, and export it back over its file. Then
regenerate the compiled Fennel and check it.

Every block below is a whole command: paste it into any shell, started from
any directory. Each block's first line finds the repository, so nothing
carries over from one block to the next. From inside the repository it asks
git. From anywhere else, set `AL_REPO` to the repository's absolute path
first.

To make the compiler print the `length` kind as `(# x)` instead of
`(length x)`:

```sh
R=${AL_REPO:-$(git rev-parse --show-toplevel)}
mkdir -p "$R/target"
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

Keep `target/edit.db` and `target/edit.root` from the import until the
export.

The last two blocks regenerate and check:

1. `just reseed` compiles the changed compiler until it compiles itself to
   itself, runs the examples in `al-bootstrap/examples.fnl` with it, and
   only then writes `al-bootstrap/seed.fnl`. It compiles the shared
   program with the new seed into `al-bootstrap/shared.fnl`, and reseeds
   again if that changed it, since the seed loads `shared.fnl`. It then
   compiles the other programs with the new seed into their `.fnl` files.
2. `just bootstrap` checks the result from a fresh database and runs the
   examples again.
3. Run `just test`. A change to what the compiler or the show program
   prints also changes the text that the tests expect.

Commit the source with the regenerated files.

## When a check fails

- An example gives the wrong value. Reseed writes nothing, and names each
  wrong example with its expected value, its actual value, and the Fennel
  it compiled to. Either the change is wrong, or the old seed compiled it
  wrong and the mistake carried over; for that case, see "When the seed
  can't compile the compiler" in `al-bootstrap/bootstrap.sh`.
- A change adds a compiler feature. Add an example for it to
  `al-bootstrap/examples.fnl`, because the examples catch only what they
  exercise.
- `al` itself stops working. `al` is these programs, so a broken compiled
  program can break the commands that would fix it. Restore the generated
  files with `jj restore` or `git checkout`, which brings `al` back; then
  `just reseed` works on the fixed source.

## Shell pitfalls

- Quote a name with `>` or `<` in it, such as `'string->fennel'`. The shell
  reads an unquoted `>` as a redirect, so `al set-name 30 string->fennel`
  names the node `string-` and writes a file called `fennel`.
- Use shell quoting such as `$'a\nb'` to put a control character in a
  string.
- A name or value that starts with `-` reads as an option, except for a
  string's text and an operator. Put `--` before it to pass it as is.

For how the programs are written, and what each one does, see
[al-bootstrap/programs/README.md](../al-bootstrap/programs/README.md).
