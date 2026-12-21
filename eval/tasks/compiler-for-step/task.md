The compiler always writes a `for` loop's step, so a `for` node compiles to
`(for [i start stop step] body...)` even when it counts by one. Make it
leave the step out when the step is the int literal 1:

```
(for [i 1 3] body...)
```

Fennel's `for` counts by one when it has no step, so the loop runs the
same.

Only an `int` node whose value is 1 is left out. Every other step is still
written, as before: another int such as 2 or -1, and any other node, even
one that evaluates to 1, such as the symbol `one` or `(- 2 1)`. Everything
else about the `for` form stays as it is, and so does every other kind.

The change is to the compiler only, so `al compile` and the seed change,
and `al show` still shows every step, a step of 1 included. The compiler's
own source has `for` loops that count by one, so the seed's text changes
when it is regenerated.
