# Shared helpers design

## Goal

Stop copying helpers between Al programs. `string->fennel` is defined in six
programs (the compiler, the show program, the checker, the export program,
the outline program, and the edit program) and `label-in` in two (the
checker and the outline program), and a test keeps the copies equal. Give
each one definition that the other programs use.

Out of scope: the other copied helpers. `map`, `plain-forms`, and
`as-written` stay in the compiler and the show program, and `leaf?` in the
checker and the export program, with the test that keeps their copies
equal. The same mechanism can take them later.

## Capabilities

1. A program can use another program's value. The CLI already does: it
   `require`s the store, the checker, and the edit program, which Fennel
   finds as compiled modules on its path.
2. A ninth program, the shared program (`programs/shared.al.fnl`), holds
   the shared helpers. Its value is a table of them, `{"string->fennel"
   string->fennel "label-in" label-in}`, and the seed compiles it to
   `al-bootstrap/shared.fnl` as it does the other programs.
3. A program that uses a helper binds it in its top-level `do` where the
   copy used to be, so the code that calls it doesn't change:

   ```fennel
   (local shared (require "shared"))
   (local string->fennel shared.string->fennel)
   ```

4. Every `al` command prints what it printed before.

## The compiler, the checker, the store, and the CLI

None of them changes. `require` is an ordinary call of a global, and
`shared.string->fennel` an ordinary multi-symbol, both of which the
checker already accepts and the compiler already compiles. The checker
doesn't look for the module, as it doesn't for the store the CLI requires:
a missing module is Fennel's error when the program loads. The store holds
the shared program as it holds any other.

The compiler is the one program whose use of `shared` reaches the
bootstrap. Compiling a string literal calls `string->fennel`, so the
seed's output, and with it the seed itself, depends on the `shared.fnl`
it loads. The seed is no longer a fixed point alone: the seed and
`shared.fnl` together are one, the seed compiling the compiler to the seed
and the shared program to `shared.fnl`.

## bootstrap.sh

One rule finds the module: a compiled program loads the `shared.fnl` next
to it. Every command that runs a compiled program passes fennel
`--add-fennel-path DIR/?.fnl` for the program's directory DIR. `bin/al`
already puts `al-bootstrap` on the path, and the tests run with it there.

The rule keeps a copy of `al-bootstrap` self-contained, which the tests
that edit a copy rely on: the copy's seed loads the copy's `shared.fnl`.
The stages and rounds that `check` and `reseed` write into OUT need a
`shared.fnl` there too, so they copy one in first. `check SEED` takes the
one next to SEED, the module it checks, and `reseed FROM TREE OUT DEST`
the one next to DEST, the module the new seed will load.

`shared` is first in the list of programs, so `bootstrap` checks
`shared.fnl` is current, which is the second half of the fixed point, and
the checker runs on the shared program.

`regenerate` has no single right order, because each of the seed and
`shared.fnl` is compiled with the other. It goes:

1. Compile the shared program with FROM into `DIR/shared.fnl`. FROM loads
   the `shared.fnl` next to it, if it uses one.
2. Reseed the compiler, its rounds loading `DIR/shared.fnl`.
3. Compile the shared program with the new seed. If `DIR/shared.fnl`
   changed, go back to step 2 from the new seed.
4. Compile the other programs.

Step 3 changes the file only when the shared program's change alters how
the shared program's own strings compile, such as a change to the escapes
`string->fennel` writes. Then a second pass settles it. More than a few
passes means the pair has no fixed point, and regenerate fails as reseed
does.

Step 1 is also how the first seed that uses `shared` came about: the old
seed defined `string->fennel` itself, so it compiled the shared program
without loading anything.

## Ruled out

- Splicing a program's helpers into the programs that use them, either in
  bootstrap.sh before compiling or in the compiler. Each compiled file
  would stay self-contained and the seed a fixed point alone. But the tree
  in the store would no longer be the program that runs, so `al show` and
  `al compile` would print code that refers to a helper it doesn't define,
  unless the store learns a reference to another program, a new kind the
  checker, the compiler, the show program, and the export program would
  all have to handle. `require` needs none of that.
- An import node kind, such as `(import shared string->fennel)`. It names
  the same module `require` does, with a kind every program has to learn.
- A `FENNEL_PATH` set once for the whole script. It would point every
  program at one directory, so a stage in OUT and the seed in DIR couldn't
  load different `shared.fnl` files, which regenerate needs while the pair
  settles.
- Calling `shared.string->fennel` at each use site. It would change every
  call, and binding a local keeps the diff to the definitions.
