Add Fennel's `while` loop to Al as a node kind, `while`. A `while` node has
no fields besides `:kind` and `:children`. Its first child is the condition,
and the rest, at least one, are the body:

```
{:kind :while :children [CONDITION BODY ...]}
```

The programs don't need to use `while` themselves; they only need to
support it.

The compiler compiles a `while` to `(while condition body...)`, and `al
show` shows it the same way, for example `(while (< i 3) (set i (+ i 1)))`.

The checker accepts a `while` with a condition and at least one body
expression. With fewer children it refuses the node with this message, in
the style of the other kinds' child counts:

```
a :while node has at least 2 children (the condition, then the body), but this one has 1 children
```

The error is about the `while` node itself, so its path ends at that node.
The checker's message for an unknown kind lists `while` after `for`:

```
unknown node kind :float: expected int, bool, str, nil, sym, if, call, list, length, fn, let, do, local, var, set, each, for, while, table, ".", or a Fennel operator such as "+"
```

`while` stays refused as a symbol, and so as a call's head, as it is now.

The store accepts and loads `while` nodes, and `al import` and `al export`
handle them, so an exported `while` imports again.

Add `al insert-while CONDITION BODY...`, in the style of the other insert
commands: it takes the condition's entity ID and then one or more body
entity IDs, all positional, inserts the node, and prints its entity ID. With
no body ID it is a usage error, as `al insert-do` with no ID is. Its usage
line is `al --db <FILE> insert-while <CONDITION> <BODY>...`, and `al help`
lists it with the other commands, so it lists 37 commands before "Other
commands:" where it listed 36. Like every command, `al help insert-while`
and `al insert-while --help` print its help with that usage line.

`al tree` shows a `while`'s children with plain position labels, as it does
for a `do`:

```
3 while
1   1: int 1
2   2: int 2
```

`insert-child` and `remove-child` work on a `while`'s body the way they do
on an `each`'s body: the condition at position 1 stays fixed, and the body
expressions are at positions 2 onward. For a `while` with two body
expressions, `insert-child` takes positions 2 to 4, and `remove-child`
positions 2 to 3; any other position is refused with the usual message, for
example

```
error: entity 3 (a `while` node) has no position 1 for insert-child: use 2 to 4
```

Removing the last body expression is refused by the checker with the
message above. The list of kinds in the message that `insert-child` and
`remove-child` give for a node with a fixed number of children includes
`while` after `for`, and `set-op` refuses a `while` as it refuses a `do`.
