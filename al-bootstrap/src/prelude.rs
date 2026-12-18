//! List and string helpers that the Al programs here bind first.
//!
//! Al has no library, so each program binds these in its own top-level let.
//! [`prelude`] returns the bindings for that let, so the compiler and the
//! show program define them once in Rust and identically in Al.

use crate::expr::*;

/// The bindings, in order: `range-map`, `map`, `join-from`, `join`, and
/// `cat`.
pub fn prelude() -> Vec<(&'static str, Expr)> {
    vec![
        // (range-map f i n) is [(f i) (f (+ i 1)) ... (f n)].
        (
            "range-map",
            func(
                &["f", "i", "n"],
                if_(
                    op(">", var("i"), var("n")),
                    list(vec![]),
                    concat(
                        list(vec![app("f", vec![var("i")])]),
                        app(
                            "range-map",
                            vec![var("f"), op("+", var("i"), int(1)), var("n")],
                        ),
                    ),
                ),
            ),
        ),
        (
            "map",
            func(
                &["f", "xs"],
                app(
                    "range-map",
                    vec![
                        func(&["i"], app("f", vec![index(var("xs"), var("i"))])),
                        int(1),
                        length(var("xs")),
                    ],
                ),
            ),
        ),
        // (join-from xs sep i) joins elements i through the last.
        (
            "join-from",
            func(
                &["xs", "sep", "i"],
                if_(
                    op("==", var("i"), length(var("xs"))),
                    index(var("xs"), var("i")),
                    str_cat(
                        index(var("xs"), var("i")),
                        str_cat(
                            var("sep"),
                            app(
                                "join-from",
                                vec![var("xs"), var("sep"), op("+", var("i"), int(1))],
                            ),
                        ),
                    ),
                ),
            ),
        ),
        (
            "join",
            func(
                &["xs", "sep"],
                if_(
                    op("==", length(var("xs")), int(0)),
                    string(""),
                    app("join-from", vec![var("xs"), var("sep"), int(1)]),
                ),
            ),
        ),
        (
            "cat",
            func(&["parts"], app("join", vec![var("parts"), string("")])),
        ),
    ]
}

/// `(cat [parts...])`: the parts concatenated.
pub fn cat(parts: Vec<Expr>) -> Expr {
    app("cat", vec![list(parts)])
}
