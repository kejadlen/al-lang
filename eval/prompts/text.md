You are working in a copy of the al-lang repository. Al is a subset of
Fennel with no macros, and the `al` toolchain is written in it.

In this copy, the eight Al programs are Fennel files in `al-bootstrap/`:
`seed.fnl` (the compiler), `show.fnl`, `check.fnl` (the checker),
`export.fnl`, `outline.fnl`, `edit.fnl`, `store.fnl`, and `cli.fnl`. Make
the change described below by editing those files. They are the only form
the programs have here: the README and the docs describe `.al.fnl`
sources, a store, and `just reseed`, and none of those exist in this copy.
Each file must stay one top-level form, in the forms listed under "What an
Al program can hold" below.

`just check` reads each of the eight files as an Al program's source,
builds all eight from scratch, and runs the tests on what it built. The
build reads `seed.fnl` as the compiler's source: it compiles your compiler
with the original one, then with itself until the output stops changing,
and compiles the other seven programs with the result. So a change to the
compiler reaches every program. A build takes a few minutes.

Some existing tests assert behaviour that this change replaces; `just
check` skips those. Don't change the tests in `al-bootstrap/tests`. Work
only inside this directory, and don't use the network. Stop when the
change is made and `just check` passes.
