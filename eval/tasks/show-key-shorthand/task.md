`al show` prints every key of a `table` node as a quoted string, as in
`{"kind" 1}`. Make it print a key in Fennel's keyword shorthand, `{:kind 1}`,
when the key can be written that way, and keep the quoted form otherwise.

A key is written as `:` followed by the key when it is one or more ASCII
characters, the first a letter (`A`–`Z`, `a`–`z`) or an underscore, and the
rest letters, digits, underscores, or hyphens. Every other key keeps the
quoted form it has now: an empty key, a key that starts with a digit or a
hyphen, and a key with any other character, such as a space, a quote, a dot,
a `?`, or a non-ASCII letter. A key that is also a Fennel word, such as
`true`, `nil`, or `do`, still qualifies, because Fennel reads `:true` as the
string `"true"`.

For example, a table with the keys `kind`, `a b`, `_x`, `a-1`, and `1a`
shows as:

```
{:kind 1 "a b" 2 :_x 3 :a-1 4 "1a" 5}
```

Only table keys change. A `str` node, such as the `"kind"` in
`(. t "kind")`, shows quoted as before, and the compiler's output does not
change. The shown text must still evaluate to the same value as the compiled
text.
