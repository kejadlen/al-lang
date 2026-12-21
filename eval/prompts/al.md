You are working in a copy of the al-lang repository. Al is a subset of
Fennel with no macros, and the `al` toolchain is written in it.

In this copy, the eight Al programs live in a store, not in files:
`compiler`, `show`, `check` (the checker), `export`, `outline`, `edit`,
`store`, and `cli`. `alx programs` lists them, and the `alx` command
reads and changes them. `docs/alx.md` explains `alx`; read it first. Make
the change described below with `alx`.

The files `al-bootstrap/seed.fnl`, `show.fnl`, `check.fnl`, and the rest
are the programs' compiled output, so editing them has no effect. The
README and the docs describe `.al.fnl` sources and `just reseed`, which
don't exist in this copy.

`just check` exports the eight programs from the store, builds all eight
from scratch, copies the compiled programs into `al-bootstrap/`, and runs
the tests on what it built. The build compiles the compiler with the
original one, then with itself until the output stops changing, and
compiles the other seven programs with the result. So a change to the
compiler reaches every program. A build takes a few minutes.

Some existing tests assert behaviour that this change replaces; `just
check` skips those. Don't change the tests in `al-bootstrap/tests`. Work
only inside this directory, and don't use the network. Stop when the
change is made and `just check` passes.
