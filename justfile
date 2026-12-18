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

# Build the self-hosted compiler and check that it reaches a fixed point.
# Output goes to target/bootstrap.
bootstrap:
    #!/usr/bin/env bash
    set -euo pipefail
    out=target/bootstrap
    rm -rf "$out"
    mkdir -p "$out"
    cargo build -q --workspace
    al() { cargo run -q --bin al -- --db "$out/al.db" "$@"; }
    id=$(cargo run -q --bin build-compiler -- "$out/al.db")
    al compile "$id" > "$out/stage1.fnl"
    al export "$id" > "$out/compiler.fnl"
    fennel al-bootstrap/driver.fnl "$out/stage1.fnl" "$out/compiler.fnl" > "$out/stage2.fnl"
    fennel al-bootstrap/driver.fnl "$out/stage2.fnl" "$out/compiler.fnl" > "$out/stage3.fnl"
    if ! diff -u "$out/stage2.fnl" "$out/stage3.fnl"; then
        echo "bootstrap: stage2.fnl and stage3.fnl differ, so the compiler has no fixed point" >&2
        exit 1
    fi
    echo "bootstrap: stage2.fnl and stage3.fnl are identical ($out)"
