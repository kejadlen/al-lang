default:
    just --list

# Run the tests in al-bootstrap/tests: every file at once, or the FILES given
test *files:
    fennel --add-fennel-path al-bootstrap/?.fnl al-bootstrap/tests/run.fnl {{ files }}

# The `al` command, the Al CLI
al := "bin/al"

# Imports the Al programs from their source, al-bootstrap/programs/*.al.fnl,
# into a fresh database. Then seed -> stage1 -> stage2 -> stage3 on the
# compiler, which must reach a fixed point equal to the checked-in seed
# (al-bootstrap/seed.fnl), and the seed must compile each other program to
# its checked-in al-bootstrap/NAME.fnl. Output goes to target/bootstrap.
#
# Check that the seed and the compiled programs are current
bootstrap:
    al-bootstrap/bootstrap.sh bootstrap {{ quote(al) }} al-bootstrap target/bootstrap

# Run this after changing an Al program (see docs/guide.md), and commit the
# regenerated files with the change. It compiles the compiler with FROM
# (default: the seed), then with each result, until it reaches a fixed
# point, and writes that to al-bootstrap/seed.fnl. Then it compiles the other
# programs with the new seed into al-bootstrap/NAME.fnl. If the seed can't
# compile the change, see "When the seed can't compile the compiler" in
# al-bootstrap/bootstrap.sh. Output goes to target/reseed.
#
# Regenerate the seed and the compiled programs from their source
reseed from="al-bootstrap/seed.fnl":
    al-bootstrap/bootstrap.sh regenerate {{ quote(al) }} al-bootstrap target/reseed {{ quote(from) }}
