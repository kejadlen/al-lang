# Tutorial: your first Al Lang programs

In this tutorial you build six small programs in Al Lang: some arithmetic, a
recursive factorial, a greeting, two table reads, and a loop that sums a
list. Each time you see the result by compiling the program to Fennel and
running it. Then you edit a stored program in place, and at the end you run
the compiler that Al wrote for itself.

Al programs are Fennel programs without macros. You never type them as
text. Instead, you build each one node by node with the `al` command, and
`al show` prints it back as Fennel.

You need `cargo`, `just`, `fennel`, and `lua` 5.4 with the `lsqlite3` module
on your PATH; the dev shell (`nix develop`) has them all. The `al` command is
itself an Al program run under `fennel`, so `fennel` is required for every
command, not only when you run a compiled program.

## Build the CLI

From the repository root, build the part of the CLI that is still Rust,
which prints `--help` and usage errors:

```
cargo build
```

The `al` command is `bin/al`, which runs the Al CLI and hands `--help` and
command lines it can't parse to `target/debug/al-rust`. Add it to your PATH for this
shell, so the commands below work as written:

```
export PATH="$PWD/bin:$PATH"
```

Run every command in this tutorial from the repository root.

Every `al` command requires `--db` to specify which program (database file)
you're working with. There is no default, so you always name the program
explicitly.

## Create a program

Al Lang programs live in a SQLite database. Each command you run changes
the database and prints the ID of the entity it created.

Start by inserting two literal integers:

```
$ al --db hello.db insert-literal 2
1
$ al --db hello.db insert-literal 3
2
```

Entity 1 holds the value 2. Entity 2 holds the value 3.

Now multiply them:

```
$ al --db hello.db insert-op '*' 1 2
3
```

Entity 3 is a `*` node, `(* 2 3)`. Its children are entities 1 and 2.

Insert one more literal and add it to the product:

```
$ al --db hello.db insert-literal 1
4
$ al --db hello.db insert-op + 3 4
5
```

Entity 5 is the root of the program, `(+ (* 2 3) 1)`.

## View the program

The `show` command prints any subtree as Fennel. The text comes from the
show program, an Al program that `al show` runs under `fennel`:

```
$ al --db hello.db show 5
(+ (* 2 3) 1)
```

You can show any node, not just the root:

```
$ al --db hello.db show 3
(* 2 3)
```

The `tree` command prints the same subtree one node per line, each with its
entity ID and its position in its parent:

```
$ al --db hello.db tree 5
5 +
3   1: *
1     1: int 2
2     2: int 3
4   2: int 1
```

## Run the program

The `compile` command turns a subtree into a Fennel expression and prints it.
It runs the compiler that Al wrote for itself, under `fennel`:

```
$ al --db hello.db compile 5
(+ (* 2 3) 1)
```

Fennel runs on Lua 5.4. Pass the compiled expression to `fennel` to run it:

```
$ fennel --eval "$(al --db hello.db compile 5)"
7
```

You built a program by inserting nodes into a SQLite database. No text was
parsed. The CLI checked each insertion, so you can't create a node that
refers to an entity that doesn't exist, or give `not` two operands.

## Try a macro

Fennel has macros, and Al doesn't. Try to insert the symbol
`import-macros`, which would load some:

```
$ al --db hello.db insert-sym import-macros
Error: 
   0: `import-macros` is a Fennel macro form, and Al has no macros: a program is the tree in the store, and a macro would run a different program from the one stored

Location:
   al-cli/src/fennel.rs:155

Backtrace omitted. Run with RUST_BACKTRACE=1 environment variable to display it.
Run with RUST_BACKTRACE=full to include source snippets.
```

Nothing was inserted. Every other command that takes a name refuses the
macro forms the same way.

## Define a recursive function

Next, you build a factorial function and call it with 10. This is the
program, as `al show` will print it:

```
(do (fn fact [n] (if (<= n 1) 1 (* n (fact (- n 1))))) (fact 10))
```

You build the tree from the inside out, because each node refers to children
that already exist. Start with the test `(<= n 1)`. A symbol, inserted with
`insert-sym`, refers to a name, here the parameter `n`:

```
$ al --db fact.db insert-sym n
1
$ al --db fact.db insert-literal 1
2
$ al --db fact.db insert-op '<=' 1 2
3
```

Now build the recursive branch, `(* n (fact (- n 1)))`. A call's first child
is the function to call, and the rest are its arguments:

```
$ al --db fact.db insert-sym n
4
$ al --db fact.db insert-sym fact
5
$ al --db fact.db insert-sym n
6
$ al --db fact.db insert-literal 1
7
$ al --db fact.db insert-op - 6 7
8
$ al --db fact.db insert-call 5 8
9
$ al --db fact.db insert-op '*' 4 9
10
```

Put the test, the base case (entity 2, the literal 1), and the recursive
branch into an `if`. Then wrap it in a function named `fact` with one
parameter, `n`. The function's body is passed with `--body`:

```
$ al --db fact.db insert-if 3 2 10
11
$ al --db fact.db insert-fn --name fact n --body 11
12
$ al --db fact.db show 12
(fn fact [n] (if (<= n 1) 1 (* n (fact (- n 1)))))
```

Finally, build the call `(fact 10)` and put the function and the call in a
`do`:

```
$ al --db fact.db insert-sym fact
13
$ al --db fact.db insert-literal 10
14
$ al --db fact.db insert-call 13 14
15
$ al --db fact.db insert-do 12 15
16
```

View and run the program:

```
$ al --db fact.db show 16
(do (fn fact [n] (if (<= n 1) 1 (* n (fact (- n 1))))) (fact 10))
$ fennel --eval "$(al --db fact.db compile 16)"
3628800
```

Notice that the function calls itself by the name `fact`, and the call after
it in the `do` uses that name too. A `fn` with a name works as it does in
Fennel. Look at the Fennel that `compile` produced:

```
$ al --db fact.db compile 16
(do (fn fact [n] (if (<= n 1) 1 (* n (fact (- n 1))))) (fact 10))
```

It is the same text that `show` printed, so you can also run what `show`
prints:

```
$ fennel --eval "$(al --db fact.db show 16)"
3628800
```

## Join strings

Strings have their own nodes, and `..` joins them. Build
`(.. "Hello, " (tostring 7))`. The symbol `tostring` is Lua's own function,
so it needs no definition:

```
$ al --db text.db insert-string 'Hello, '
1
$ al --db text.db insert-sym tostring
2
$ al --db text.db insert-literal 7
3
$ al --db text.db insert-call 2 3
4
$ al --db text.db insert-op .. 1 4
5
$ al --db text.db show 5
(.. "Hello, " (tostring 7))
$ fennel --eval "$(al --db text.db compile 5)"
Hello, 7
```

A string with quotes in it needs no escaping when you insert it. `export`,
which prints the tree as a Fennel table, escapes it for you:

```
$ al --db text.db insert-string 'say "hi"'
6
$ al --db text.db export 6
{:kind :str :value "say \"hi\""}
```

The first line marks the text as an Al export. You will need it later, when
you load an export back in.

## Read from tables

Insert three numbers and collect them into a list:

```
$ al --db lists.db insert-literal 10
1
$ al --db lists.db insert-literal 20
2
$ al --db lists.db insert-literal 30
3
$ al --db lists.db insert-list 1 2 3
4
$ al --db lists.db show 4
[10 20 30]
```

Read the second element with `.`, and take the length:

```
$ al --db lists.db insert-literal 2
5
$ al --db lists.db insert-dot 4 5
6
$ al --db lists.db show 6
(. [10 20 30] 2)
$ fennel --eval "$(al --db lists.db compile 6)"
20
$ al --db lists.db insert-length 4
7
$ al --db lists.db show 7
(# [10 20 30])
$ fennel --eval "$(al --db lists.db compile 7)"
3
```

Notice that index 2 gave 20: lists count from 1, as Lua's tables do. Notice
also that `show` printed the length as `(# ...)`, which Fennel reads the same
as `(length ...)`.

A table can also have keys. Build `{"x" 3 "y" 4}`, with each entry written
as `KEY=ENTITY-ID`, and read its `y`:

```
$ al --db lists.db insert-literal 3
8
$ al --db lists.db insert-literal 4
9
$ al --db lists.db insert-table x=8 y=9
10
$ al --db lists.db show 10
{"x" 3 "y" 4}
$ al --db lists.db insert-string y
11
$ al --db lists.db insert-dot 10 11
12
$ al --db lists.db show 12
(. {"x" 3 "y" 4} "y")
$ fennel --eval "$(al --db lists.db compile 12)"
4
```

Export the table to see how the tree looks as data:

```
$ al --db lists.db export 10
{:kind :table :keys ["x" "y"] :children [
; "x"
{:kind :int :value 3}
; "y"
{:kind :int :value 4}
]}
```

This is what Al's own compiler reads, as a later section shows. Each node
starts a line, and each `]}` closes one node. Nothing is indented, so when
an edit wraps a node in a new one, the wrapped node's lines don't change.

## Sum a list with a loop

Now you sum the list `[10 20 30]` with this program:

```
(do (var sum 0) (each [_ x (ipairs [10 20 30])] (set sum (+ sum x))) sum)
```

A `var` is a local that `set` can change. Declare `sum`, starting at 0:

```
$ al --db lists.db insert-literal 0
13
$ al --db lists.db insert-var sum 13
14
```

The loop walks the list with Lua's `ipairs`. The list is entity 4, the one
you built in the last section. A node can be a child in more than one
place:

```
$ al --db lists.db insert-sym ipairs
15
$ al --db lists.db insert-call 15 4
16
```

The loop's body is `(set sum (+ sum x))`. The first child of a `set` is
the name it changes:

```
$ al --db lists.db insert-sym sum
17
$ al --db lists.db insert-sym sum
18
$ al --db lists.db insert-sym x
19
$ al --db lists.db insert-op + 18 19
20
$ al --db lists.db insert-set 17 20
21
```

Build the `each`. It binds `_` to each position and `x` to each element:

```
$ al --db lists.db insert-each _ x --iterator 16 --body 21
22
```

Put the `var`, the loop, and a final `sum` into a `do`, and run it:

```
$ al --db lists.db insert-sym sum
23
$ al --db lists.db insert-do 14 22 23
24
$ al --db lists.db show 24
(do (var sum 0) (each [_ x (ipairs [10 20 30])] (set sum (+ sum x))) sum)
$ fennel --eval "$(al --db lists.db compile 24)"
60
```

The value of a `do` is the value of its last expression, so the program's
value is the sum.

## Edit a program

An export is also a way back in. `import` reads an export file into a
database and prints the root's ID. Export the factorial, import it into a new
database, and print its tree. `tree` prints one node per line: the entity
ID, the node's position in its parent, and its kind and fields:

```
$ al --db fact.db export 16 > fact.fnl
$ al --db edit.db import fact.fnl
17
$ al --db edit.db tree 17
17 do
13   1: fn fact [n]
12     1: if
 3       1: <=
 1         1: sym n
 2         2: int 1
 4       2: int 1
11       3: *
 5         1: sym n
10         2: call
 6           1: sym fact
 9           2: -
 7             1: sym n
 8             2: int 1
16   2: call
14     1: sym fact
15     2: int 10
```

The import made new entities, so the IDs differ from `fact.db`. Entity 15 is
the 10. Change it to 5 where it stands, with `set-value`:

```
$ al --db edit.db set-value 15 5
$ al --db edit.db show 17
(do (fn fact [n] (if (<= n 1) 1 (* n (fact (- n 1))))) (fact 5))
$ fennel --eval "$(al --db edit.db compile 17)"
120
```

Edits change nodes in place, so the root is still entity 17 and every command
you ran before still applies to it. Other commands swap a child
(`set-child`, `replace`), add or remove a child where the count can vary
(`insert-child`, `remove-child`), and rename things (`set-name`, `set-op`,
`set-params`, `set-names`). `al --help` lists them all. This is how the
compiler itself is edited, as
[al-bootstrap/programs/README.md](../al-bootstrap/programs/README.md)
describes.

## Run the compiler that Al wrote

Al's compiler is itself an Al program, and `al compile` runs a checked-in copy
of it, compiled to Fennel: the seed, `al-bootstrap/seed.fnl`. The compiler's
source is a file of the same kind as `fact.fnl`,
`al-bootstrap/programs/compiler.al.fnl`. The recipe `just bootstrap` imports
it into a fresh database and exports it. Then it uses the seed to compile the
compiler (stage 1), uses that result to compile it again (stage 2), and once
more (stage 3). It runs the example programs in `al-bootstrap/examples.fnl`
through stage 2, checks that the other programs' compiled Fennel is current,
and runs the checker on every program:

```
$ just bootstrap
cargo build -q --bin al-rust
al-bootstrap/bootstrap.sh bootstrap 'bin/al' al-bootstrap target/bootstrap
bootstrap: the seed, stage2.fnl, and stage3.fnl are identical (target/bootstrap)
examples: target/bootstrap/stage2.fnl compiles all 26 examples to the right values
bootstrap: al-bootstrap/show.fnl is current (target/bootstrap/show.fnl)
bootstrap: al-bootstrap/check.fnl is current (target/bootstrap/check.fnl)
bootstrap: al-bootstrap/export.fnl is current (target/bootstrap/export.fnl)
bootstrap: al-bootstrap/outline.fnl is current (target/bootstrap/outline.fnl)
bootstrap: al-bootstrap/store.fnl is current (target/bootstrap/store.fnl)
bootstrap: al-bootstrap/cli.fnl is current (target/bootstrap/cli.fnl)
bootstrap: target/bootstrap/check.fnl accepts the compiler and the other programs
```

The outputs match byte for byte, so the compiler reproduces itself, and the
seed is current. A compiler can reproduce itself and still be wrong, so the
examples check its output against values worked out by hand. The stages are
files in `target/bootstrap`.

Use the compiler on your factorial. Run `stage2.fnl`, the compiler, on the
export you made earlier, `fact.fnl`, through `driver.fnl`:

```
$ fennel al-bootstrap/driver.fnl target/bootstrap/stage2.fnl fact.fnl
(do (fn fact [n] (if (<= n 1) 1 (* n (fact (- n 1))))) (fact 10))
```

Compare this with the output of `al compile 16` above. It is the same text,
because `al compile` runs the same compiler, but here you ran the compiler
built from your database instead of the checked-in seed.

## Change the compiler

The compiler and the other Al programs are stored as export files in
`al-bootstrap/programs`. You change one the way you changed the factorial:
import it, edit it with the commands above, and export it back over its file.
Then the generated files go stale: `just bootstrap` fails and tells you to run
`just reseed`. That recipe compiles the compiler until it reaches a fixed
point, rewrites `al-bootstrap/seed.fnl`, and recompiles the other programs
into `al-bootstrap/show.fnl` and the rest. Commit the source with the
generated files. A change
the old seed can't compile needs two reseeds. The
[programs README](../al-bootstrap/programs/README.md) walks through an edit
from start to finish, and the Bootstrap section of the
[README](../README.md#changing-an-al-program) describes
both cases.

## Clean up

Delete the databases and the exported file to start fresh:

```
rm hello.db fact.db edit.db text.db lists.db fact.fnl
```

## Where to go next

- [Node kinds](plans/2026-12-18-bootstrap-design.md#node-kinds) lists every
  node kind and the command that inserts it.
- [The Language section of the README](../README.md#language) says why Al is
  Fennel without macros.
- [Bootstrap design](plans/2026-12-18-bootstrap-design.md) explains how the
  stages fit together.
- [Al programs](../al-bootstrap/programs/README.md) says what the compiler and
  show programs output and how to edit them.
