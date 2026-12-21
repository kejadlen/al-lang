## What an Al program can hold

Al is a subset of Fennel with no macros. A program can use `fn`, `let`,
`local`, `var`, `set`, `if`, `do`, `each`, `for` (always with a step, as in
`(for [i 1 n 1] ...)`), calls, `.`, `length`, lists, tables with string
keys, the operators `+ - * / // % .. = not= < > <= >= and or not`, and
integer, string, boolean, and nil literals. Lua's library is there by name,
such as `table.insert` and `string.format`.

It can't use `when`, `unless`, `case`, `match`, `icollect`, `collect`,
`#(...)`, `->`, `while`, `lambda`, method calls with `:`, or
destructuring. A program that uses one is refused, and the error names
the part that was refused.
