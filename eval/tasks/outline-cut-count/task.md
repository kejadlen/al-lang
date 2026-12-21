`al tree ID --depth N` ends the line of a node at the depth limit with
` ...` when its children are left out. Make that line also say how many
children were left out:

```
13 let [fact]
10   1 fact: fn fact [n] ... (1 child)
12   2 body: call ... (2 children)
```

The suffix is ` ... (1 child)` when one child is left out and
` ... (N children)` for any other number. N counts only the node's direct
children, not every node below them.

A node with no children still has nothing left out, so its line gets no
suffix, even at the depth limit. Nothing else about `al tree` or `al path`
changes: a tree without `--depth`, and every line above the limit, look as
they do now.
