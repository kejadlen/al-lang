Add Fennel's bitwise operators to Al as operator node kinds, spelled as in
Fennel: `band`, `bor`, `bxor`, `bnot`, `lshift`, and `rshift`. Like the
existing operators, each has no fields besides `:kind` and `:children`, and
its children are its operands:

```
{:kind :band :children [A B ...]}
```

The programs don't need to use these operators themselves; they only need
to support them. They need Lua 5.3 or later at run time, which the dev
shell's Lua satisfies.

`band`, `bor`, and `bxor` take two or more operands, `lshift` and `rshift`
exactly two, and `bnot` exactly one.

The compiler compiles each to `(op operands...)`, as it does the other
operators, for example `(band 12 10 6)` or `(bnot 0)`, and `al show` shows
them the same way.

The checker accepts each with an allowed number of operands, and refuses
any other count with a message in the style of the other operators, about
the node itself, so its path ends at that node:

```
a :band node has at least 2 children (the operands), but this one has 1 children
a :lshift node has 2 children (the operands), but this one has 3 children
a :bnot node has 1 child (the operand), but this one has 2 children
```

The six names stay refused as symbols, and so as a call's head, as they
are now.

The store accepts and loads the six kinds, `al tree` shows them with plain
position labels, as it does for `+`, and `al import` and `al export` handle
them, so an exported one imports again.

`al insert-op` and `al set-op` accept the six names, as they do the other
operators. As for the others, the checker refuses an operator whose operand
count doesn't fit, with the message above, so `set-op` to `bnot` on a node
with two operands is refused. The message both give for an unknown operator
lists the new ones after `not`:

```
invalid operator: == (expected +, -, *, /, //, %, .., =, not=, <, >, <=, >=, and, or, not, band, bor, bxor, bnot, lshift, or rshift (and length, the length kind))
```

`insert-child` and `remove-child` work on the new operators' operands as
they do on any operator's.
