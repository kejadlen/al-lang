# Tutorial: your first Al Lang program

This tutorial walks you through building and running a small arithmetic
program in Al Lang. By the end you will have computed `(+ (* 2 3) 1)` and
seen the result `7`, by compiling it to Fennel and running it.

## Build the CLI

From the repository root:

```
cargo build --release
```

The binary is at `target/release/al`. All commands below assume you run `al`
from the repository root. If you prefer, add it to your PATH or use
`cargo run --release --` in place of `al`.

Every command requires `--db` to specify which program (database file)
you're working with. There is no default — you always name the program
explicitly.

## Create a program

Al Lang programs live in a SQLite database. Each command you run modifies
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
$ al --db hello.db insert-operation '*' 1 2
3
```

Entity 3 is an operation node: `(* 2 3)`. Its children are entities 1 and 2.

Insert one more literal and add it to the product:

```
$ al --db hello.db insert-literal 1
4
$ al --db hello.db insert-operation '+' 3 4
5
```

Entity 5 is the root of the program: `(+ (* 2 3) 1)`.

## View the program

The `show` command prints a read-only textual representation of any subtree:

```
$ al --db hello.db show 5
(+ (* 2 3) 1)
```

You can show any node, not just the root:

```
$ al --db hello.db show 3
(* 2 3)
```

## Run the program

The `compile` command turns a subtree into a Fennel expression and prints it:

```
$ al --db hello.db compile 5
(+ (* 2 3) 1)
```

Fennel runs on Lua 5.4. Pass the compiled expression to `fennel` to run it:

```
$ fennel --eval "$(al --db hello.db compile 5)"
7
```

## What just happened

You built an AST by inserting nodes into a SQLite database. No text was
parsed. The CLI validated each insertion — you cannot create an operation
with the wrong number of operands or reference a nonexistent entity. The
program was always in a valid state.

The database file `hello.db` in your current directory holds the entire
program. Each `--db` path is a separate program — you can have as many as
you like.

## Clean up

Delete the database to start fresh:

```
rm hello.db
```
