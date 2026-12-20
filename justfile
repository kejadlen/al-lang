default:
    just --list

build:
    cargo build

check:
    cargo fmt --check
    cargo clippy --workspace -- -D warnings

fmt:
    cargo fmt

test:
    cargo test

coverage:
    cargo llvm-cov --workspace --html
    @echo "Coverage report: target/llvm-cov/html/index.html"

# The `al` command: the Al CLI, which hands commands it doesn't handle yet
# to the Rust binary that `cargo build` makes
al := "bin/al"

# Imports the compiler and the show program from their source,
# al-bootstrap/programs/*.al.fnl, into a fresh database. Then seed -> stage1
# -> stage2 -> stage3 on the compiler, which must reach a fixed point equal
# to the checked-in seed (al-bootstrap/seed.fnl), and the seed must compile
# the show program to al-bootstrap/show.fnl. Output goes to target/bootstrap.
#
# Check that the seed and the compiled show program are current
bootstrap:
    cargo build -q --bin al-rust
    al-bootstrap/bootstrap.sh bootstrap {{ quote(al) }} al-bootstrap target/bootstrap

# Run this after changing the compiler or the show program (see
# al-bootstrap/programs/README.md), and commit the seed and
# al-bootstrap/show.fnl with the change. It compiles the compiler with FROM
# (default: the seed), then with each result, until it reaches a fixed
# point, and writes that to al-bootstrap/seed.fnl. Then it compiles the show
# program with the new seed into al-bootstrap/show.fnl. If the seed can't
# compile the change, see "When the seed can't compile the compiler" in
# al-bootstrap/bootstrap.sh. Output goes to target/reseed.
#
# Regenerate the seed and the compiled show program from their source
reseed from="al-bootstrap/seed.fnl":
    cargo build -q --bin al-rust
    al-bootstrap/bootstrap.sh regenerate {{ quote(al) }} al-bootstrap target/reseed {{ quote(from) }}
