# alx design

## Goal

Give the al arm of the [eval](2026-12-21-eval-design.md) tools made for a
model to call. The `al` CLI builds a tree one node per command, which costs
a model a call per node. `alx` takes new code as a Fennel fragment, so one
call replaces or adds a whole subtree, and it still addresses every edit by
node ID and runs the checker on every write.

Taking fragments as text changes what the eval tests. The README's claim is
that Al has no parser and so no syntax errors by construction. `alx` reads
fragments with a reader, so the claim under test is narrower: addressing
code by node and checking every edit beats editing a file.

The tasks were frozen before this design was written, so the tools aren't
shaped to them.

## Capabilities

1. List the programs in the store and their root IDs.
2. Find nodes in a program by name, kind, or text, with each match's ID and
   the definitions it sits in.
3. Show a subtree as Fennel, and outline it one node per line with IDs.
4. Replace a node with a fragment, insert a fragment as a child, and remove
   a child.
5. Refer to an existing node by ID inside a fragment, so wrapping or moving
   a subtree doesn't mean retyping it.
6. Check every write. A refused write leaves every program as it was and
   reports the checker's message and path.

Out of scope: references by node ID in place of names, undo, the
node-by-node `insert-*` commands, and any change to Al's own programs.

## Components

Everything is in `eval/tools/`:

- `read.fnl`, the reader, turns a fragment into Al nodes. It grew from the
  test helper `al-bootstrap/tests/support/from-fennel.fnl` and adds the
  reference form.
- `alx.fnl` is the command. It holds no rules about what a valid tree is:
  it calls the pinned `al`'s store, checker, show program, outline program,
  and edit program.
- `bin/alx` runs it under `fennel`.
- `guide.md` tells a model what each subcommand is for, with examples
  about a made-up program so that they hint at no task. The workspace has
  it as `docs/alx.md`. The forms a fragment can hold are in
  `eval/prompts/language.md`, which both arms' prompts include.
- `tests.fnl` tests the command against a store holding one small program.

The model reaches `alx` through the shell, which both arms have, so the
arms' tool lists are the same and they differ only in where the programs
live.

## Interactions

`bin/alx` puts two directories on fennel's path: the `al-bootstrap` of the
repository named by `ALX_PINNED`, and `eval/tools`. `ALX_PINNED` is a copy
of the pinned commit outside the workspace, so an edit to the programs in
the store can't break `alx`. `ALX_DB` names the store, and the file
`$ALX_DB.roots` holds a `NAME ID` line per program.

A write goes as follows:

1. Read the fragment from stdin into nodes.
2. Run the checker on the fragment, with each node it refers to in place.
3. Insert the fragment's new nodes into the store.
4. Apply the edit to each parent with the edit program, and check each
   changed parent with the checker's one-node mode.
5. Write the changed parents in one transaction.

Steps 3 and 5 are separate transactions. A write refused at step 4 leaves
the fragment's nodes in the store, in no tree, where no program can reach
them.

## Contracts

```
alx programs
alx find PROGRAM [--name NAME] [--kind KIND] [--text TEXT]
alx show ID
alx outline ID [--depth N]
alx replace ID                              (fragment on stdin)
alx insert PARENT POSITION [--name NAME]    (fragment on stdin)
alx remove PARENT POSITION
```

- `programs` prints one `NAME ID` line per program.
- `find` prints one line per match, at most 50: the ID, a tab, the node's
  line as `al tree` prints it, and, when the node is inside named
  definitions, a tab and `in fn NAME > local NAME`. The filters combine:
  `--name` matches a node's name, parameters, bound names, or keys exactly,
  `--kind` its kind, and `--text` a substring of a string's value or of a
  name. It needs at least one filter.
- `show` prints the subtree as `al show` does, and `outline` as `al tree`
  does.
- `replace` puts the fragment everywhere the node is a child, as `al
  replace` does, and prints the new node's ID. It refuses a program's root.
  The guide warns that a node used in several places changes in all of
  them.
- `insert` adds the fragment at POSITION where the parent's child count
  varies, as `al insert-child` does, and prints the new node's ID. `--name`
  gives the name of a let binding or the key of a table entry.
- `remove` takes out the child at POSITION, as `al remove-child` does.

A fragment is one Fennel form, in the forms Al has. In a fragment, `$123`
stands for the node with entity ID 123. Al's symbols can't start with `$`,
so the form takes no name away. A fragment that is only a reference puts
that node in place and inserts nothing.

Positions are numbered as `al tree` shows them. An error goes to stderr as
`error: MESSAGE` with exit status 1, and a usage error exits with 2.
