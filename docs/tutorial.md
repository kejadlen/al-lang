# Tutorial: your first Al Lang programs

This tutorial walks you through four small programs in Al Lang. You will
compute `(+ (* 2 3) 1)`, a factorial, a greeting, and a list, and each time
you will see the result by compiling the program to Fennel and running it. At
the end you will run the compiler that Al wrote for itself.

You need `cargo`, `just`, `fennel`, and `lua` 5.4 on your PATH. `al compile`
runs Al's own compiler under `fennel`, so `fennel` is required whenever you
compile, not only when you run the result.

## Build the CLI

From the repository root:

```
cargo build --release
```

The binary is at `target/release/al`. Add it to your PATH for this shell, so
the commands below work as written:

```
export PATH="$PWD/target/release:$PATH"
```

Run every command in this tutorial from the repository root.

Every `al` command requires `--db` to specify which program (database file)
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

You built an AST by inserting nodes into a SQLite database. No text was
parsed. The CLI validated each insertion, so you cannot create an operation
with the wrong number of operands or reference a nonexistent entity.

## Define a function

Next you will build a factorial function and call it with 10. We will write
it as Al's `show` form prints it:

```
(let [fact (fn [n] (if (<= n 1) 1 (* n (fact (- n 1)))))] (fact 10))
```

You build the tree from the inside out, because each node refers to children
that already exist. Start with the test `(<= n 1)`. Variables refer to a
name, here the parameter `n`:

```
$ al --db fact.db insert-variable n
1
$ al --db fact.db insert-literal 1
2
$ al --db fact.db insert-operation '<=' 1 2
3
```

Now the recursive branch, `(* n (fact (- n 1)))`. The call's first argument
is the function to call, and the rest are its arguments:

```
$ al --db fact.db insert-variable n
4
$ al --db fact.db insert-variable fact
5
$ al --db fact.db insert-variable n
6
$ al --db fact.db insert-literal 1
7
$ al --db fact.db insert-operation '-' 6 7
8
$ al --db fact.db insert-call 5 8
9
$ al --db fact.db insert-operation '*' 4 9
10
```

Put the test, the base case (entity 2, the literal 1), and the recursive
branch into an `if`, then wrap it in a function of one parameter, `n`. The
function's body is passed with `--body`:

```
$ al --db fact.db insert-if 3 2 10
11
$ al --db fact.db insert-function n --body 11
12
```

Bind the function to the name `fact` with `insert-let`. The binding is written
`NAME=ENTITY-ID`, and the body is the call `(fact 10)`:

```
$ al --db fact.db insert-variable fact
13
$ al --db fact.db insert-literal 10
14
$ al --db fact.db insert-call 13 14
15
$ al --db fact.db insert-let fact=12 --body 15
16
```

View and run the program:

```
$ al --db fact.db show 16
(let [fact (fn [n] (if (<= n 1) 1 (* n (fact (- n 1)))))] (fact 10))
$ fennel --eval "$(al --db fact.db compile 16)"
3628800
```

Notice that the function calls itself by the name `fact`. Every `let` lets its
names see each other, so no special recursive form is needed. Look at the
Fennel that `compile` produced:

```
$ al --db fact.db compile 16
(do (var al-fact nil) (set al-fact (fn [al-n] (if (<= al-n 1) 1 (* al-n (al-fact (- al-n 1)))))) (al-fact 10))
```

Notice that every name now starts with `al-`. The compiler adds the prefix so
that your names can never clash with Fennel's own. See
[Names](plans/2026-12-18-bootstrap-design.md#names) for the naming rules.

## Join strings

Strings have their own nodes. Build `(.. "Hello, " (int->string 7))`:

```
$ al --db text.db insert-string 'Hello, '
1
$ al --db text.db insert-literal 7
2
$ al --db text.db insert-string-operation 'int->string' 2
3
$ al --db text.db insert-string-operation '..' 1 3
4
$ al --db text.db show 4
(.. "Hello, " (int->string 7))
$ fennel --eval "$(al --db text.db compile 4)"
Hello, 7
```

A string with quotes in it needs no escaping when you insert it. `export`,
which prints the tree as a Fennel table, escapes it for you:

```
$ al --db text.db insert-string 'say "hi"'
5
$ al --db text.db export 5
{:kind :str :value "say \"hi\""}
```

## Build a list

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

Read the second element and take the length:

```
$ al --db lists.db insert-literal 2
5
$ al --db lists.db insert-index 4 5
6
$ fennel --eval "$(al --db lists.db compile 6)"
20
$ al --db lists.db insert-length 4
7
$ fennel --eval "$(al --db lists.db compile 7)"
3
```

Notice that index 2 gave 20: lists count from 1.

Now append 40. Appending is a `concat` with a one-element list:

```
$ al --db lists.db insert-literal 40
8
$ al --db lists.db insert-list 8
9
$ al --db lists.db insert-concat 4 9
10
$ al --db lists.db show 10
(++ [10 20 30] [40])
```

Export the list to see how the tree looks as data:

```
$ al --db lists.db export 10
{:kind :concat
 :children [{:kind :list
             :children [{:kind :int :value 10}
                        {:kind :int :value 20}
                        {:kind :int :value 30}]}
            {:kind :list
             :children [{:kind :int :value 40}]}]}
```

This table is what Al's own compiler reads, as the next section shows.

## Run the compiler that Al wrote

Al's compiler is itself an Al program, and `al compile` runs a checked-in copy
of it, compiled to Fennel: the seed, `al-bootstrap/seed.fnl`. The recipe
`just bootstrap` inserts the compiler into a database and exports it. Then it
uses the seed to compile the compiler (stage 1), uses that result to compile it
again (stage 2), and once more (stage 3):

```
$ just bootstrap
al-bootstrap/bootstrap.sh check al-bootstrap/seed.fnl target/bootstrap/compiler.fnl target/bootstrap
bootstrap: the seed, stage2.fnl, and stage3.fnl are identical (target/bootstrap)
```

The outputs match byte for byte, so the compiler reproduces itself, and the
seed is current. The stages are files in `target/bootstrap`.

Use the compiler on your factorial. Export the program, then run
`stage2.fnl`, the compiler, on the export through `driver.fnl`:

```
$ al --db fact.db export 16 > fact.fnl
$ fennel al-bootstrap/driver.fnl target/bootstrap/stage2.fnl fact.fnl
(do (var al-fact nil) (set al-fact (fn [al-n] (if (<= al-n 1) 1 (* al-n (al-fact (- al-n 1)))))) (al-fact 10))
```

Compare this with the output of `al compile 16` above. It is the same text,
because `al compile` runs the same compiler, but here you ran the compiler
built from your database instead of the checked-in seed.

## Change the compiler

When you change the compiler's source, `al-bootstrap/seed.fnl` goes stale, and
`just bootstrap` fails and tells you to run `just reseed`. That recipe compiles
the compiler until it reaches a fixed point and rewrites the seed; commit the
new seed with your change. A change the old seed can't compile needs two
reseeds. The Bootstrap section of the [README](../README.md#changing-the-compiler)
describes both cases.

## Clean up

Delete the databases and the exported file to start fresh:

```
rm hello.db fact.db text.db lists.db fact.fnl
```

## Where to go next

- [Export and compile contract](plans/2026-12-18-bootstrap-design.md#contracts)
  lists every node kind.
- [Bootstrap design](plans/2026-12-18-bootstrap-design.md) explains how the
  stages fit together.
