//! The self-hosted compiler: an Al program from an exported tree to Fennel.
//!
//! The program's value is its `compile-node` function. Given a tree in the
//! shape `al export` emits (see `Database::export` in al-lib), it returns
//! the same Fennel source that `al compile` prints for that tree, character
//! for character, including the `al-` prefix on every name. Matching stage 0
//! exactly is stricter than the fixed point needs, but it gives every node
//! kind a precise expected output, which the tests check.
//!
//! An unknown `:kind` (or `:strop` operator) compiles to a call to
//! `unknown-node-kind`, a symbol no Al name compiles to and Fennel does not
//! define, so loading the output fails with Fennel's "unknown identifier"
//! error naming it. Al has no way to raise an error itself.

use al_lib::strings::StringOp;

use crate::expr::*;

/// The compiler program, ready to [`Expr::insert`].
pub fn compiler() -> Expr {
    let_(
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
            (
                "fennel-name",
                func(&["name"], str_cat(string("al-"), var("name"))),
            ),
            (
                "fennel-op",
                func(
                    &["op"],
                    if_(
                        op("==", var("op"), string("/")),
                        string("//"),
                        if_(
                            op("==", var("op"), string("==")),
                            string("="),
                            if_(op("==", var("op"), string("!=")), string("not="), var("op")),
                        ),
                    ),
                ),
            ),
            (
                "unknown",
                func(
                    &["what"],
                    cat(vec![
                        string("(unknown-node-kind "),
                        string_to_fennel(var("what")),
                        string(")"),
                    ]),
                ),
            ),
            // (compile-child node i) compiles the node's ith child.
            (
                "compile-child",
                func(
                    &["node", "i"],
                    app(
                        "compile-node",
                        vec![index(field(var("node"), "children"), var("i"))],
                    ),
                ),
            ),
            // (spaced node) is every child compiled, joined by spaces.
            (
                "spaced",
                func(
                    &["node"],
                    app(
                        "join",
                        vec![
                            app(
                                "map",
                                vec![var("compile-node"), field(var("node"), "children")],
                            ),
                            string(" "),
                        ],
                    ),
                ),
            ),
            ("compile-let", compile_let()),
            ("compile-strop", compile_strop()),
            ("compile-node", compile_node()),
        ],
        var("compile-node"),
    )
}

fn node() -> Expr {
    var("node")
}

/// `(cat [parts...])`: the parts concatenated.
fn cat(parts: Vec<Expr>) -> Expr {
    app("cat", vec![list(parts)])
}

fn compile_child(i: i64) -> Expr {
    app("compile-child", vec![node(), int(i)])
}

fn spaced() -> Expr {
    app("spaced", vec![node()])
}

/// `(do (var al-a nil) ... (set al-a value) ... body)`.
fn compile_let() -> Expr {
    let name_i = app("fennel-name", vec![index(var("names"), var("i"))]);
    func(
        &["node"],
        let_(
            vec![
                ("names", field(node(), "names")),
                ("n", length(var("names"))),
                (
                    "vars",
                    app(
                        "range-map",
                        vec![
                            func(
                                &["i"],
                                cat(vec![string("(var "), name_i.clone(), string(" nil)")]),
                            ),
                            int(1),
                            var("n"),
                        ],
                    ),
                ),
                (
                    "sets",
                    app(
                        "range-map",
                        vec![
                            func(
                                &["i"],
                                cat(vec![
                                    string("(set "),
                                    name_i,
                                    string(" "),
                                    app("compile-child", vec![node(), var("i")]),
                                    string(")"),
                                ]),
                            ),
                            int(1),
                            var("n"),
                        ],
                    ),
                ),
                (
                    "body",
                    app("compile-child", vec![node(), op("+", var("n"), int(1))]),
                ),
            ],
            cat(vec![
                string("("),
                app(
                    "join",
                    vec![
                        concat(
                            list(vec![string("do")]),
                            concat(var("vars"), concat(var("sets"), list(vec![var("body")]))),
                        ),
                        string(" "),
                    ],
                ),
                string(")"),
            ]),
        ),
    )
}

fn compile_strop() -> Expr {
    // Stage 0's own template, split around its argument, so both stages emit
    // the same escaping code.
    let template = StringOp::StringToFennel.fennel(&["\0".to_string()]);
    let (before, after) = template
        .split_once('\0')
        .expect("the template contains its argument");
    let is = |name: &str| op("==", var("op"), string(name));
    func(
        &["node"],
        let_(
            vec![("op", field(node(), "op"))],
            if_(
                is(".."),
                cat(vec![string("(.. "), spaced(), string(")")]),
                if_(
                    is("int->string"),
                    cat(vec![string("(tostring "), compile_child(1), string(")")]),
                    if_(
                        is("string->fennel"),
                        cat(vec![string(before), compile_child(1), string(after)]),
                        app("unknown", vec![str_cat(string("strop "), var("op"))]),
                    ),
                ),
            ),
        ),
    )
}

/// Dispatches on `:kind`, one arm per node kind in the export contract.
fn compile_node() -> Expr {
    let value = || field(node(), "value");
    let arms = vec![
        ("int", int_to_string(value())),
        ("bool", if_(value(), string("true"), string("false"))),
        (
            "op",
            cat(vec![
                string("("),
                app("fennel-op", vec![field(node(), "op")]),
                string(" "),
                spaced(),
                string(")"),
            ]),
        ),
        ("if", cat(vec![string("(if "), spaced(), string(")")])),
        (
            "fn",
            cat(vec![
                string("(fn ["),
                app(
                    "join",
                    vec![
                        app("map", vec![var("fennel-name"), field(node(), "params")]),
                        string(" "),
                    ],
                ),
                string("] "),
                compile_child(1),
                string(")"),
            ]),
        ),
        ("var", app("fennel-name", vec![field(node(), "name")])),
        ("call", cat(vec![string("("), spaced(), string(")")])),
        ("let", app("compile-let", vec![node()])),
        ("str", string_to_fennel(value())),
        ("strop", app("compile-strop", vec![node()])),
        ("list", cat(vec![string("["), spaced(), string("]")])),
        ("index", cat(vec![string("(. "), spaced(), string(")")])),
        (
            "length",
            cat(vec![string("(length "), compile_child(1), string(")")]),
        ),
        (
            "concat",
            // The locals r, _, and v can't capture Al names, which all carry
            // the al- prefix.
            cat(vec![
                string("(let [r []] (each [_ v (ipairs "),
                compile_child(1),
                string(")] (table.insert r v)) (each [_ v (ipairs "),
                compile_child(2),
                string(")] (table.insert r v)) r)"),
            ]),
        ),
        (
            "field",
            cat(vec![
                string("(. "),
                compile_child(1),
                string(" "),
                string_to_fennel(field(node(), "name")),
                string(")"),
            ]),
        ),
    ];
    let dispatch = arms.into_iter().rev().fold(
        app("unknown", vec![var("kind")]),
        |otherwise, (kind, compiled)| if_(op("==", var("kind"), string(kind)), compiled, otherwise),
    );
    func(
        &["node"],
        let_(vec![("kind", field(node(), "kind"))], dispatch),
    )
}
