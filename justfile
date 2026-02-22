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
