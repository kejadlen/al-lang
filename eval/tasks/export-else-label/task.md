`al export` writes a comment before each value of a `let` (`; NAME`, then
`; in` before the body) and before each value of a `table` (the key, such
as `; "do"`). Make it also label the else branch of an `if`.

An `if`'s children are a condition and a branch, more pairs of the same,
then an optional else. When an `if` has an odd number of children, three or
more, its last child is the else, and the export writes the line `; else`
before it, as it writes `; in` before a let's body. No other child of an
`if` gets a label, and an `if` with an even number of children has no else
and gets no label.

For example, the export program turns
`{:kind :if :children [{:kind :bool :value true} {:kind :int :value 1} {:kind :int :value 2}]}`
into this text:

```
{:kind :if :children [
{:kind :bool :value true}
{:kind :int :value 1}
; else
{:kind :int :value 2}
]}
```

The labels of `let` and `table` don't change. `al import` must still read
what `al export` prints, giving back the same tree.
