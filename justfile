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
# fixed point equal to the checked-in seed (al-bootstrap/seed.fnl). Output
# goes to target/bootstrap.
#
# Check that the seed compiles the compiler to a fixed point equal to itself
bootstrap: (export-compiler "target/bootstrap")
    al-bootstrap/bootstrap.sh check al-bootstrap/seed.fnl target/bootstrap/compiler.fnl target/bootstrap

# Run this after changing the compiler, and commit the seed with the change.
# It compiles the compiler with FROM (default: the seed), then with each
# result, until it reaches a fixed point, and writes that to
# al-bootstrap/seed.fnl. If the seed can't compile the change, see "When
# the seed can't compile the compiler" in al-bootstrap/bootstrap.sh.
# Output goes to target/reseed.
#
# Regenerate the seed from the compiler source
reseed from="al-bootstrap/seed.fnl": (export-compiler "target/reseed")
    al-bootstrap/bootstrap.sh reseed {{ quote(from) }} target/reseed/compiler.fnl target/reseed al-bootstrap/seed.fnl

# Build the compiler into a fresh OUT/al.db and export it to OUT/compiler.fnl
[private]
export-compiler out:
    #!/usr/bin/env bash
    set -euo pipefail
    out={{ quote(out) }}
    rm -rf "$out"
    mkdir -p "$out"
    cargo build -q --workspace
    id=$(cargo run -q --bin build-compiler -- "$out/al.db")
    cargo run -q --bin al -- --db "$out/al.db" export "$id" > "$out/compiler.fnl"
