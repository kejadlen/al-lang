# Working with alx

The Al programs in this workspace live in a store, not in files. `alx`
reads and changes them. You find a node, look at it, and put a Fennel
fragment in its place, and `alx` checks every change before it writes.

## Find your way

- `alx programs` lists each program and the ID of its root.
- `alx find PROGRAM --name NAME` finds every node with that name: the
  definition and each use. Add `--kind fn` (or `local`, `sym`, and so on)
  to narrow it, or search with `--text TEXT` for part of a string or name.
  Each line starts with the node's ID.
- `alx show ID` prints the subtree at ID as Fennel. Read this before
  changing a node.
- `alx outline ID --depth 1` prints the node and its children, one per
  line, each with its ID and its position. Use it to get the ID of a part
  of something you have shown.

IDs stay the same while you work, except that a node you replace gets a new
ID, which `alx replace` prints.

## Change a program

Each of these reads one Fennel form from stdin. A here-document keeps the
shell from changing it:

```sh
alx replace 168 <<'EOF'
(fn compile-let [node]
  (.. "(let [" (bindings node node.names as-written) "] " (spaced-from node 2) ")"))
EOF
```

- `alx replace ID` puts the form in the node's place.
- `alx insert PARENT POSITION` adds the form as a child at POSITION, moving
  later children on. A program's root is a `do`, so a new helper is an
  insert on the root, before the forms that use it. Add `--name NAME` when
  the child is a let binding or a table entry.
- `alx remove PARENT POSITION` takes a child out.

In a form, `$123` stands for the node with ID 123 as it is now. To wrap a
node, replace it with a form that mentions it:

```sh
echo '(if (= kind "while") (compile-while node) $201)' | alx replace 201
```

Prefer a small replacement to a large one: replace the expression that
changes, not the function around it.

## What a form can hold

Al is a subset of Fennel with no macros. A form can use `fn`, `let`,
`local`, `var`, `set`, `if`, `do`, `each`, `for` (always with a step, as in
`(for [i 1 n 1] ...)`), calls, `.`, `length`, lists, tables with string
keys, the operators `+ - * / // % .. = not= < > <= >= and or not`, and
integer, string, boolean, and nil literals. Lua's library is there by name,
such as `table.insert` and `string.format`.

It can't use `when`, `unless`, `case`, `match`, `icollect`, `collect`,
`#(...)`, `->`, `while`, `lambda`, method calls with `:`, or
destructuring. `alx` refuses such a form and says which part it refused.

## When a change is refused

`alx` prints `error:` and the reason, exits with status 1, and leaves the
programs as they were. The reason is the checker's, with the path to the
node it is about, so fix the form and run the command again.
