Add a read command, `al count ID`, that prints how many nodes of each kind
are in the subtree at ID, the root included.

It prints one line per kind that occurs in the subtree: the kind, one
space, and the number, as `KIND N`. A kind that doesn't occur gets no line.
The lines are sorted by kind name in byte order, the order Lua's
`table.sort` gives strings, so the operator kinds such as `+`, `.`, and `..`
come before the kinds that are words. For `(do (+ 1 2) (. t "k") (.. "a"
"b"))` it prints

```
+ 1
. 1
.. 1
do 1
int 2
str 3
sym 1
```

A node that is a child in several places, such as an int that is both
elements of a list, counts once for each place, just as `al tree` prints a
line for each. So the numbers add up to the number of lines `al tree ID`
prints.

The counting belongs in the outline program, as a request beside the ones
behind `al tree` and `al path`: given `{:count TREE}`, where TREE is a
loaded tree as `store.load` returns it, the outline program returns the
text above, its lines joined by newlines with no trailing newline. The CLI
loads the tree, runs the outline program on that request, and prints the
result followed by a newline.

If ID doesn't exist, `al count` fails as `al tree` does: it writes `error:
entity not found: ID` to stderr, prints nothing to stdout, and exits with
status 1.

`al count` goes in `al help`'s "Read the store" group, on the line right
after `path`. It takes exactly one argument, named `<ENTITY_ID>`, so
`al help count` and `al count --help` describe it with the usage line

```
Usage: al --db <FILE> count <ENTITY_ID>
```

Nothing else changes: `al tree` and `al path` print what they print now.
