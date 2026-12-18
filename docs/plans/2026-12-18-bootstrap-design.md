# Bootstrap design

## Goal

Make Al self-hosting: the Al-to-Fennel compiler is itself an Al program, and it
compiles itself. Fennel is the intermediate language and Lua 5.4 is the runtime.
The Rust tree-walking interpreter goes away; Rust stays as the stage-0 compiler
and as the tooling that edits the AST store.

## Capabilities

1. Stage 0, in `al-lib`, compiles an AST subtree to Fennel source, and `fennel`
   runs the result on Lua.
2. The language grows until a compiler can be written in it: named functions,
   recursion, let bindings, strings, a list or table type, and string building.
3. The compiler is an Al program, inserted node by node through the AST API like
   any other program.
4. A fixed point marks success: stage 1 compiles the compiler to stage 2, stage 2
   compiles it to stage 3, and stage 2 and stage 3 are byte-identical.

Out of scope: static types, Merkle IDs, the visualizer, and d3j-based diffing.
Al needs no I/O primitives; see [Interactions](#interactions).

## Components

- The `al-lib` store stays SQLite and stays the source of truth. It gains node
  kinds as features land.
- `compile` in `al-lib` is the stage-0 emitter: Rust that turns a subtree into
  Fennel source.
- `export` in `al-lib` serializes a subtree as a Fennel table literal. That
  format is the self-hosted compiler's input contract.
- The runtime is Fennel on Lua 5.4, provided by the flake. Al primitives map
  directly onto Lua's standard library, with no prelude until one is needed.
- The compiler is an Al program in `al.db`: a pure function from an exported
  tree to a string of Fennel source.
- `driver.fnl` is glue, not Al. It loads a compiled compiler and an exported
  tree, calls one on the other, and prints the result.
- A `just` recipe builds each stage and checks the fixed point.

## Interactions

Every compiled program is a Fennel module whose value is its root expression's
value. For the compiler, that value is its compile function.

The following commands build and check the bootstrap:

```sh
al compile <compiler-id> > stage1.fnl                    # stage 0, Rust
al export <compiler-id> > compiler.fnl
fennel driver.fnl stage1.fnl compiler.fnl > stage2.fnl   # stage 1, Lua
fennel driver.fnl stage2.fnl compiler.fnl > stage3.fnl   # stage 2, Lua
diff stage2.fnl stage3.fnl                               # the fixed point
```

`stage1.fnl` comes from the Rust emitter and may differ textually from
`stage2.fnl`; only stage 2 and stage 3 must match.

The driver keeps parsing out of Al. Reading the export from stdin as text would
mean writing a parser in Al, which is the step Al exists to skip:

```fennel
(local fennel (require :fennel))
(let [[compiler-path tree-path] arg
      compile (fennel.dofile compiler-path)
      tree (fennel.dofile tree-path)]
  (print (compile tree)))
```

## Contracts (milestone 1)

Milestone 1 covers only the node kinds that exist today: integers, booleans,
operators, and conditionals. Each later language feature gets its own design
doc, as conditionals did.

### `compile(entity_id: i64) -> Result<String>`

Returns a Fennel expression for the subtree. Integers and booleans print as
literals, and a conditional prints as `(if cond then else)`. Operators map as
follows:

| Al                  | Fennel              |
|---------------------|---------------------|
| `+ - * < > <= >=`   | unchanged           |
| `/`                 | `//`                |
| `==`                | `=`                 |
| `!=`                | `not=`              |

Al adopts Lua 5.4's integer semantics: floor division (`-7 / 2` is `-4`),
wrapping overflow, and a Lua error on division by zero.

### `export(entity_id: i64) -> Result<String>`

Returns the subtree as a Fennel table literal. Every node has a `:kind`. Leaves
carry a `:value` and have no `:children`; operators carry an `:op`. Children are
positional, mirroring the store's `children` table:

```fennel
{:kind :if
 :children [{:kind :op :op "=="
             :children [{:kind :int :value 1}
                        {:kind :int :value 1}]}
            {:kind :int :value 42}
            {:kind :int :value 0}]}
```

### CLI

- `al compile <entity-id>` prints Fennel source.
- `al export <entity-id>` prints the table literal.
- `al eval` is removed.

### Flake

The dev shell provides `lua5_4` and `lua54Packages.fennel`, so Fennel runs on
Lua 5.4. nixpkgs has no top-level `fennel`.

## Testing

Each existing `eval` test becomes a compile test: compile the program, run it
through `fennel`, and assert on the module's value. Cases involving negative
division or division by zero change to Lua semantics.

Once compile tests cover everything the `eval` tests did, delete `eval`,
`Value`, and `Error::DivisionByZero`, and update `docs/tutorial.md` and the
README's design decisions.

## What this enables next

Functions, let bindings, strings, and lists, each designed separately. Then the
compiler program, `driver.fnl`, and the fixed-point recipe.
