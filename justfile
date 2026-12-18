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

# Seed -> stage1 -> stage2 -> stage3 on the compiler, which must reach a
# fixed point equal to the checked-in seed (al-bootstrap/seed.fnl). Then the
# seed must compile the show program to al-bootstrap/show.fnl. Output goes to
# target/bootstrap.
#
# Check that the seed and the compiled show program are current
bootstrap: (export-programs "target/bootstrap")
    al-bootstrap/bootstrap.sh check al-bootstrap/seed.fnl target/bootstrap/compiler.fnl target/bootstrap
    al-bootstrap/bootstrap.sh check-program al-bootstrap/seed.fnl target/bootstrap/show-tree.fnl target/bootstrap/show.fnl al-bootstrap/show.fnl

# Run this after changing the compiler or the show program, and commit the
# seed and al-bootstrap/show.fnl with the change. It compiles the compiler
# with FROM (default: the seed), then with each result, until it reaches a
# fixed point, and writes that to al-bootstrap/seed.fnl. Then it compiles
# the show program with the new seed into al-bootstrap/show.fnl. If the seed
# can't compile the change, see "When the seed can't compile the compiler" in
# al-bootstrap/bootstrap.sh. Output goes to target/reseed.
#
# Regenerate the seed and the compiled show program from their source
reseed from="al-bootstrap/seed.fnl": (export-programs "target/reseed")
    al-bootstrap/bootstrap.sh reseed {{ quote(from) }} target/reseed/compiler.fnl target/reseed al-bootstrap/seed.fnl
    al-bootstrap/bootstrap.sh program al-bootstrap/seed.fnl target/reseed/show-tree.fnl target/reseed/show.fnl al-bootstrap/show.fnl al-bootstrap/src/printer.rs

# Build the compiler and the show program into a fresh OUT/al.db and export
# them to OUT/compiler.fnl and OUT/show-tree.fnl
[private]
export-programs out:
    #!/usr/bin/env bash
    set -euo pipefail
    out={{ quote(out) }}
    rm -rf "$out"
    mkdir -p "$out"
    cargo build -q --workspace
    # export_program PROGRAM TREE-FILE
    export_program() {
        local id
        id=$(cargo run -q --bin build-program -- "$1" "$out/al.db")
        cargo run -q --bin al -- --db "$out/al.db" export "$id" > "$2"
    }
    export_program compiler "$out/compiler.fnl"
    export_program show "$out/show-tree.fnl"
