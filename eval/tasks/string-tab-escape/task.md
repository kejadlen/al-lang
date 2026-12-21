`string->fennel` writes a string as a Fennel string literal. It escapes a
tab as the decimal escape `\009`, like any other control character. Make it
escape a tab as `\t`.

Only the tab changes. `"`, `\`, and a newline are still `\"`, `\\`, and
`\n`, and every other control character is still a three-digit decimal
escape: a carriage return is `\013`, not `\r`. A digit after a tab needs no
care, so a tab followed by `7` is `\t7`.

The helper is copied into six programs: the compiler, the show program, the
checker, the export program, the outline program, and the edit program.
Change every copy, so that every place one of them quotes a string writes a
tab as `\t`:

- `al compile` and `al show`, for a `str` node's value and a table's keys.
- `al export`, for a `str` node's value, a table's `:keys`, and the
  `; "key"` comment before each of a table's children.
- `al tree` and `al path`, for a `str` line such as `str "a\tb"` and a
  table key's label such as `1 "a\tb": nil`.
- The checker's messages and paths: a duplicate key such as
  `duplicate key "a\tb": the keys in :keys must differ`, an invalid symbol
  such as `invalid symbol "x\ty": ...`, and a table key on a path line.
- The edit program's refusal of a value, as `al set-value` prints it:

  ```
  invalid value "1\t2" for an `int` node: expected a 64-bit integer such as 5 or -7
  ```

Fennel reads `\t` as a tab, so compiled and shown programs still evaluate to
the same strings, and `al import` still reads what `al export` prints.
