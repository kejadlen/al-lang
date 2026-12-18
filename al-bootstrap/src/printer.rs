//! The show program: an Al program from an exported tree to `al show` text.
//!
//! The program's value is its `show-node` function. Given a tree in the
//! shape `al export` emits, it returns read-only, Lisp-style text for
//! humans: `(+ 1 2)`, `(if c t e)`, `(fn [n] body)`, `(let [name value ...]
//! body)`, a variable as its bare name, a call as `(callee args...)`, a
//! string as its quoted text, a string operation as `(.. a b)`, a list as
//! `[a b]`, and the list kinds as `(. list i)`, `(# list)`, `(++ a b)`, and
//! `(. table :name)`. List concat is `++` so it never reads as string concat
//! `..`. Names and operators print as stored, without the compiler's `al-`
//! prefix or Fennel spellings.
//!
//! `al show` runs this program, compiled to Fennel by the seed and checked
//! in as `show.fnl` (see [`crate::show`]). tests/show.rs pins the text for
//! every node kind.
//!
//! An unknown `:kind` shows as `(unknown-node-kind "kind")`, the same text
//! the compiler emits for one, in place of that node, and the rest of the
//! tree shows as usual. Al has no way to raise an error. `al show` can't
//! reach this case: it exports from the store, and export fails on a node
//! it can't read before the show program runs.

use crate::expr::*;
use crate::prelude::{cat, prelude};

/// The show program, ready to [`Expr::insert`].
pub fn printer() -> Expr {
    let_(
        prelude()
            .into_iter()
            .chain([
                // (show-child node i) shows the node's ith child.
                (
                    "show-child",
                    func(
                        &["node", "i"],
                        app(
                            "show-node",
                            vec![index(field(var("node"), "children"), var("i"))],
                        ),
                    ),
                ),
                // (spaced node) is every child shown, joined by spaces.
                (
                    "spaced",
                    func(
                        &["node"],
                        app(
                            "join",
                            vec![
                                app(
                                    "map",
                                    vec![var("show-node"), field(var("node"), "children")],
                                ),
                                string(" "),
                            ],
                        ),
                    ),
                ),
                ("show-let", show_let()),
                ("show-node", show_node()),
            ])
            .collect(),
        var("show-node"),
    )
}

fn node() -> Expr {
    var("node")
}

fn show_child(i: Expr) -> Expr {
    app("show-child", vec![node(), i])
}

fn spaced() -> Expr {
    app("spaced", vec![node()])
}

/// `(head children...)`, as an operator or string operation shows.
fn headed(head: Expr) -> Expr {
    cat(vec![string("("), head, string(" "), spaced(), string(")")])
}

/// `(let [a 1 b 2] body)`.
fn show_let() -> Expr {
    func(
        &["node"],
        let_(
            vec![
                ("names", field(node(), "names")),
                ("n", length(var("names"))),
                (
                    "pairs",
                    app(
                        "range-map",
                        vec![
                            func(
                                &["i"],
                                cat(vec![
                                    index(var("names"), var("i")),
                                    string(" "),
                                    show_child(var("i")),
                                ]),
                            ),
                            int(1),
                            var("n"),
                        ],
                    ),
                ),
            ],
            cat(vec![
                string("(let ["),
                app("join", vec![var("pairs"), string(" ")]),
                string("] "),
                show_child(op("+", var("n"), int(1))),
                string(")"),
            ]),
        ),
    )
}

/// Dispatches on `:kind`, one arm per node kind in the export contract.
fn show_node() -> Expr {
    let value = || field(node(), "value");
    let arms = vec![
        ("int", int_to_string(value())),
        ("bool", if_(value(), string("true"), string("false"))),
        ("op", headed(field(node(), "op"))),
        ("if", cat(vec![string("(if "), spaced(), string(")")])),
        (
            "fn",
            cat(vec![
                string("(fn ["),
                app("join", vec![field(node(), "params"), string(" ")]),
                string("] "),
                show_child(int(1)),
                string(")"),
            ]),
        ),
        ("var", field(node(), "name")),
        ("call", cat(vec![string("("), spaced(), string(")")])),
        ("let", app("show-let", vec![node()])),
        ("str", string_to_fennel(value())),
        ("strop", headed(field(node(), "op"))),
        ("list", cat(vec![string("["), spaced(), string("]")])),
        ("index", cat(vec![string("(. "), spaced(), string(")")])),
        (
            "length",
            cat(vec![string("(# "), show_child(int(1)), string(")")]),
        ),
        ("concat", cat(vec![string("(++ "), spaced(), string(")")])),
        (
            "field",
            cat(vec![
                string("(. "),
                show_child(int(1)),
                string(" :"),
                field(node(), "name"),
                string(")"),
            ]),
        ),
    ];
    let unknown = cat(vec![
        string("(unknown-node-kind "),
        string_to_fennel(var("kind")),
        string(")"),
    ]);
    let dispatch = arms
        .into_iter()
        .rev()
        .fold(unknown, |otherwise, (kind, shown)| {
            if_(op("==", var("kind"), string(kind)), shown, otherwise)
        });
    func(
        &["node"],
        let_(vec![("kind", field(node(), "kind"))], dispatch),
    )
}
