`al tree`, `al path`, and the path in a checker error label each child
with its position in its parent and, for some kinds, its role: `2 body: `
in a `let`, `1 iterator: ` in an `each`, `1 target: ` in a `set`. The
children of an `if` have only a position, such as `1: `. Make them show a
role too.

An `if`'s children are a condition and a branch, more pairs of the same,
then an optional else. A child at an odd position is a condition, labelled
`cond`, and a child at an even position is a branch, labelled `then`. When
the `if` has an odd number of children, three or more, its last child is
the else, labelled `else`. So the children of a five-child `if` are
labelled `1 cond: `, `2 then: `, `3 cond: `, `4 then: `, and `5 else: `,
and those of a four-child `if` are `1 cond: `, `2 then: `, `3 cond: `,
and `4 then: `.

For example, `al tree` on

```
{:kind :if :children [{:kind :bool :value true} {:kind :int :value 1} {:kind :int :value 2}]}
```

imported into an empty store prints

```
4 if
1   1 cond: bool true
2   2 then: int 1
3   3 else: int 2
```

and `al path 3` prints

```
4 if
3   3 else: int 2
```

The checker labels its error paths the same way, so `al import -` with
this tree on stdin

```
{:kind :if :children [{:kind :bool :value true} {:kind :int :value 1} {:kind :do :children []}]}
```

fails with

```
error: couldn't import -: a :do node has at least 1 child (the body), but this one has 0 children
if
  3 else: do
```

The labels of every other kind don't change.
