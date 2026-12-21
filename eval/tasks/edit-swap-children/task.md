Add an edit command, `al swap-children PARENT I J`, that exchanges the
children of PARENT at positions I and J in place.

The edit program does the swap, alongside `set-child`, `insert-child`, and
`remove-child`. The CLI adds the command next to those, in the "Edit trees
in place" group of `al help`, and runs it the way it runs them: it gives the
edit program the parent's node, checks the node that comes back with the
checker's one-node mode, and writes it to the store. On success the command
prints nothing and exits 0.

Its usage line is:

```
Usage: al --db <FILE> swap-children <PARENT> <I> <J>
```

PARENT is an entity ID, and I and J are 1-based positions among its
children. Positions are numbered as `set-child` numbers them: every child
the node has, from 1 to its number of children, so a call's callee, a let's
bindings and body, and a `for`'s start, stop, and step can all be swapped.
I and J can be the same position, which succeeds and changes nothing.
`al help` lists the command with a one-line summary, and `al help
swap-children` and `al swap-children --help` print its usage and describe
it, as they do for every other command.

Only the children move. A let's names and a table's keys stay at their
positions, so each name or key gets the other position's value. Swapping
1 and 2 in `(let [x 10 y 3] (- x y))` gives `(let [x 3 y 10] (- x y))`,
swapping 2 and 3 in that gives `(let [x 3 y (- x y)] 10)`, and swapping 1
and 2 in `{"a" 1 "b" 2}` gives `{"a" 2 "b" 1}`.

A position the node doesn't have is refused with `set-child`'s message,
naming `swap-children` as the command. I is checked before J. For an
operator node `-` with entity ID 3 and two children, `al swap-children 3 1 5`
fails with:

```
entity 3 (a `-` node) has no position 5 for swap-children: its children are at positions 1 to 2
```

A node with no children, such as an int, a sym, or an empty list, has no
position at all, so it is refused the same way, with the message ending in
`it has no children`:

```
entity 1 (an `int` node) has no position 1 for swap-children: it has no children
```

A swap can produce a node the checker refuses, such as a `set` whose target
becomes an int. The command then fails with the checker's message, and the
store is unchanged.
