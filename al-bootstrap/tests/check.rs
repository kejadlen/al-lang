//! The checker (programs/check.al.fnl, compiled to check.fnl): one case
//! per rule, each a tree, what its message says, and the path it names.

use al_bootstrap::check::{CheckError, check};
use al_lib::import::read;

/// The checker's error for `src`, split into the message and the path.
fn rejection(src: &str) -> (String, String) {
    let data = read(src).unwrap_or_else(|err| panic!("{src}: {err}"));
    match check(&data) {
        Err(CheckError::Invalid(text)) => {
            let (message, path) = text.split_once('\n').expect("a message, then a path");
            (message.to_string(), path.to_string())
        }
        other => panic!("expected {src} to be rejected, got {other:?}"),
    }
}

/// Checks each `(tree, part of the message, path)`.
fn assert_rejects(cases: &[(&str, &str, &str)]) {
    for (src, needle, want) in cases {
        let (message, path) = rejection(src);
        assert!(message.contains(needle), "{src}: {message}");
        assert_eq!(&path, want, "{src}: {message}");
    }
}

const NIL: &str = "{:kind :nil}";

#[test]
fn accepts_a_valid_tree() {
    for src in [
        "{:kind :let :names [\"a\"] :children [{:kind :int :value 1} {:kind :sym :name \"a\"}]}",
        // Fennel reads {} and [] as the same empty table.
        "{:kind :list :children {}}",
        // A comment on the last line, with no newline after it.
        "{:kind :nil} ; the end",
        "{:kind :int :value (- -9223372036854775807 1)}",
    ] {
        let data = read(src).unwrap();
        assert!(check(&data).is_ok(), "{src}: {:?}", check(&data));
    }
}

#[test]
fn refuses_what_is_not_a_node() {
    assert_rejects(&[
        (
            "[1 2]",
            "expected a node table such as {:kind :int :value 1}, not a sequence",
            "?",
        ),
        (
            "{:value 1}",
            "this table has no :kind, so it isn't a node",
            "?",
        ),
        (
            "{:kind 3}",
            ":kind must be a string such as :int, not an integer",
            "?",
        ),
        (
            "{:kind :float :value 1}",
            "unknown node kind :float: expected int, bool, str, nil, sym, if, call, list, length, fn, let, do, local, var, set, each, for, table, \".\", or a Fennel operator such as \"+\"",
            "float",
        ),
        ("{:kind \"==\" :children []}", "unknown node kind :==", "=="),
        // A macro form as a kind is just an unknown kind.
        (
            "{:kind :macro :children []}",
            "unknown node kind :macro",
            "macro",
        ),
        (
            "{:kind :list :children [{:kind :list :children [[1]]}]}",
            "expected a node table",
            "list\n  1: list\n    1: ?",
        ),
    ]);
}

#[test]
fn refuses_missing_wrong_and_unknown_fields() {
    assert_rejects(&[
        ("{:kind :int}", "this :int node needs a :value field", "int"),
        (
            "{:kind :int :value true}",
            "the :value of a :int node must be an integer, not a boolean",
            "int",
        ),
        (
            "{:kind :bool :value 1}",
            "the :value of a :bool node must be true or false, not an integer",
            "bool",
        ),
        (
            "{:kind :str :value [\"s\"]}",
            "the :value of a :str node must be a string, not a sequence",
            "str",
        ),
        (
            "{:kind :str :value :s :extra 1}",
            "a :str node has no :extra field",
            "str",
        ),
        // The first unknown field in sorted order, since a table has no order.
        (
            "{:kind :str :value :s :zz 1 :aa 2}",
            "a :str node has no :aa field",
            "str",
        ),
        (
            "{:kind :int :value 1 :children []}",
            "a :int node has no :children field",
            "int",
        ),
        (
            "{:kind :nil :value 1}",
            "a :nil node has no :value field",
            "nil",
        ),
        ("{:kind :sym}", "this :sym node needs a :name field", "sym"),
        (
            "{:kind :sym :name 1}",
            ":name must be a string, not an integer",
            "sym",
        ),
        ("{:kind :if}", "this :if node needs a :children field", "if"),
        (
            "{:kind :if :children {:a 1}}",
            ":children must be a sequence, not a table",
            "if",
        ),
        (
            "{:kind :fn :params \"n\" :children []}",
            ":params must be a sequence of names such as [\"n\"], not a string",
            "fn",
        ),
        (
            "{:kind :let :names {\"1\" \"a\"} :children []}",
            ":names must be a sequence of names such as [\"n\"], not a table",
            "let",
        ),
        (
            "{:kind :table :keys :k :children []}",
            ":keys must be a sequence of strings such as [\"n\"], not a string",
            "table",
        ),
        (
            "{:kind :fn :params [1] :children []}",
            "a name must be a string, not an integer",
            "fn",
        ),
        (
            "{:kind :fn :params [\"n\" \"n\"] :children [{:kind :int :value 1}]}",
            "duplicate name n: the names in :params must differ",
            "fn",
        ),
        (
            "{:kind :fn :name 3 :params [] :children [{:kind :nil}]}",
            ":name must be a string, not an integer",
            "fn",
        ),
        (
            "{:kind :let :names [] :children [{:kind :int :value 1}]}",
            "a :let node needs at least one name in :names",
            "let",
        ),
        (
            "{:kind :each :names [] :children [{:kind :nil} {:kind :nil}]}",
            "an :each node needs at least one name in :names",
            "each",
        ),
        (
            "{:kind :table :keys [\"a\" \"a\"] :children [{:kind :nil} {:kind :nil}]}",
            "duplicate key \"a\": the keys in :keys must differ",
            "table",
        ),
    ]);
}

#[test]
fn refuses_a_child_count_the_kind_does_not_allow() {
    let cases: Vec<(String, &str, &str)> = vec![
        (
            format!("{{:kind :if :children [{NIL}]}}"),
            "a :if node has at least 2 children (a condition and a branch, more pairs, then an optional else), but this one has 1 children",
            "if",
        ),
        (
            "{:kind :call :children []}".into(),
            "a :call node has at least 1 child (the callee), but this one has 0 children",
            "call",
        ),
        (
            format!("{{:kind :length :children [{NIL} {NIL}]}}"),
            "a :length node has 1 child (the list), but this one has 2 children",
            "length",
        ),
        (
            "{:kind :fn :params [] :children []}".into(),
            "a :fn node has at least 1 child (the body)",
            "fn",
        ),
        (
            "{:kind :do :children []}".into(),
            "a :do node has at least 1 child (the body)",
            "do",
        ),
        (
            format!("{{:kind :let :names [\"a\"] :children [{NIL}]}}"),
            "a :let node has at least 2 children (one value per name, then at least one body expression), but this one has 1 children",
            "let",
        ),
        (
            "{:kind :local :name \"x\" :children []}".into(),
            "a :local node has 1 child (the value), but this one has 0 children",
            "local",
        ),
        (
            format!("{{:kind :var :name \"x\" :children [{NIL} {NIL}]}}"),
            "a :var node has 1 child (the value), but this one has 2 children",
            "var",
        ),
        (
            format!("{{:kind :set :children [{NIL}]}}"),
            "a :set node has 2 children (target, value), but this one has 1 children",
            "set",
        ),
        (
            format!("{{:kind :each :names [\"x\"] :children [{NIL}]}}"),
            "at least 2 children (the iterator, then the body)",
            "each",
        ),
        (
            format!("{{:kind :for :name \"i\" :children [{NIL} {NIL} {NIL}]}}"),
            "at least 4 children (start, stop, step, then the body)",
            "for",
        ),
        (
            "{:kind :table :keys [\"a\"] :children []}".into(),
            "a :table node has 1 children (one value per key), but this one has 0 children",
            "table",
        ),
        (
            format!("{{:kind \".\" :children [{NIL}]}}"),
            "a :. node has at least 2 children (the table, then the keys)",
            ".",
        ),
        (
            format!("{{:kind \"%\" :children [{NIL}]}}"),
            "a :% node has 2 children (the operands), but this one has 1 children",
            "%",
        ),
        (
            format!("{{:kind :not :children [{NIL} {NIL}]}}"),
            "a :not node has 1 child (the operand), but this one has 2 children",
            "not",
        ),
        (
            "{:kind \"-\" :children []}".into(),
            "a :- node has at least 1 child (the operand), but this one has 0 children",
            "-",
        ),
        (
            format!("{{:kind \"+\" :children [{NIL}]}}"),
            "a :+ node has at least 2 children (the operands), but this one has 1 children",
            "+",
        ),
    ];
    let cases: Vec<(&str, &str, &str)> =
        cases.iter().map(|(s, m, p)| (s.as_str(), *m, *p)).collect();
    assert_rejects(&cases);
}

#[test]
fn refuses_a_set_whose_target_is_not_a_place() {
    assert_rejects(&[(
        "{:kind :set :children [{:kind :int :value 1} {:kind :nil}]}",
        "a :set node assigns to a :sym or a :. node, but its target is a :int node",
        "set",
    )]);
}

#[test]
fn refuses_symbols_fennel_would_not_read_as_the_name() {
    assert_rejects(&[
        (
            "{:kind :sym :name \"if\"}",
            "`if` is a Fennel special form or built-in macro, so it can't be a name; where Al supports the form, it is a node kind of its own",
            "sym",
        ),
        (
            "{:kind :sym :name \"2x\"}",
            "invalid symbol \"2x\": each field starts with a letter or _ and has letters, digits, and _-!?*+<>=/%, with . between the fields of a multi-symbol (for example `n`, `empty?`, or `table.insert`)",
            "sym",
        ),
        (
            "{:kind :sym :name \"a..b\"}",
            "invalid symbol \"a..b\"",
            "sym",
        ),
        ("{:kind :sym :name \"\"}", "invalid symbol \"\"", "sym"),
        (
            "{:kind :sym :name \"..\"}",
            "`..` is a Fennel special form or built-in macro",
            "sym",
        ),
        (
            "{:kind :sym :name \"nil\"}",
            "`nil` is a Fennel literal, so it can't be a name",
            "sym",
        ),
        (
            "{:kind :local :name \"a.b\" :children [{:kind :nil}]}",
            "\"a.b\" is a multi-symbol, which can name a field but can't be bound; bind a plain symbol such as `x`",
            "local",
        ),
    ]);
}

#[test]
fn refuses_macro_forms_wherever_a_symbol_goes() {
    let cases = [
        ("{:kind :sym :name \"macro\"}".to_string(), "sym"),
        ("{:kind :sym :name \"macros.x\"}".to_string(), "sym"),
        (
            "{:kind :call :children [{:kind :sym :name \"import-macros\"}]}".to_string(),
            "call\n  1: sym",
        ),
        (
            format!("{{:kind :fn :name \"eval-compiler\" :params [] :children [{NIL}]}}"),
            "fn",
        ),
        (
            format!("{{:kind :fn :params [\"macros\"] :children [{NIL}]}}"),
            "fn",
        ),
        (
            format!("{{:kind :let :names [\"macro\"] :children [{NIL} {NIL}]}}"),
            "let",
        ),
        (
            format!("{{:kind :local :name \"import-macros\" :children [{NIL}]}}"),
            "local",
        ),
        (
            format!("{{:kind :var :name \"eval-compiler\" :children [{NIL}]}}"),
            "var",
        ),
        (
            format!("{{:kind :each :names [\"macro\"] :children [{NIL} {NIL}]}}"),
            "each",
        ),
        (
            format!("{{:kind :for :name \"macros\" :children [{NIL} {NIL} {NIL} {NIL}]}}"),
            "for",
        ),
    ];
    for (src, path) in &cases {
        let (message, got) = rejection(src);
        assert!(
            message.contains("is a Fennel macro form, and Al has no macros"),
            "{src}: {message}"
        );
        assert_eq!(&got, path, "{src}");
    }
    let (message, _) = rejection("{:kind :sym :name \"macros.x\"}");
    assert!(
        message.starts_with("`macros` is a Fennel macro form"),
        "{message}"
    );
}

#[test]
fn the_path_labels_each_node_as_al_path_does() {
    let bad = "{:kind :sym :name \"2x\"}";
    let cases: Vec<(String, &str)> = vec![
        (
            format!("{{:kind :let :names [\"a\"] :children [{bad} {NIL}]}}"),
            "let [a]\n  1 a: sym",
        ),
        (
            format!("{{:kind :let :names [\"a\"] :children [{NIL} {bad}]}}"),
            "let [a]\n  2 body: sym",
        ),
        (
            format!("{{:kind :table :keys [\"k\\\"ey\"] :children [{bad}]}}"),
            "table\n  1 \"k\\\"ey\": sym",
        ),
        (
            format!("{{:kind :each :names [\"k\" \"v\"] :children [{bad} {NIL}]}}"),
            "each [k v]\n  1 iterator: sym",
        ),
        (
            format!("{{:kind :each :names [\"x\"] :children [{NIL} {bad}]}}"),
            "each [x]\n  2 body: sym",
        ),
        (
            format!("{{:kind :for :name \"i\" :children [{NIL} {NIL} {bad} {NIL}]}}"),
            "for i\n  3 step: sym",
        ),
        (
            format!("{{:kind :for :name \"i\" :children [{NIL} {NIL} {NIL} {bad}]}}"),
            "for i\n  4 body: sym",
        ),
        (
            format!("{{:kind :set :children [{{:kind :sym :name \"a\"}} {bad}]}}"),
            "set\n  2 value: sym",
        ),
        (
            format!("{{:kind :fn :name \"f\" :params [\"x\" \"y\"] :children [{bad}]}}"),
            "fn f [x y]\n  1: sym",
        ),
        (
            format!("{{:kind :fn :params [\"x\"] :children [{bad}]}}"),
            "fn [x]\n  1: sym",
        ),
        (
            format!(
                "{{:kind :do :children [{{:kind :var :name \"v\" :children [{{:kind :call :children [{{:kind :sym :name \"f\"}} {bad}]}}]}}]}}"
            ),
            "do\n  1: var v\n    1: call\n      2: sym",
        ),
    ];
    for (src, path) in &cases {
        let (message, got) = rejection(src);
        assert!(
            message.starts_with("invalid symbol \"2x\""),
            "{src}: {message}"
        );
        assert_eq!(&got, path, "{src}");
    }
}

/// The checker stops at the first error, checking a node's own fields
/// before its children, and children in order.
#[test]
fn reports_the_first_error() {
    let (message, path) =
        rejection("{:kind :list :extra 1 :children [{:kind :sym :name \"2x\"} {:kind :int}]}");
    assert_eq!(message, "a :list node has no :extra field");
    assert_eq!(path, "list");
    let (message, path) =
        rejection("{:kind :list :children [{:kind :int} {:kind :sym :name \"2x\"}]}");
    assert_eq!(message, "this :int node needs a :value field");
    assert_eq!(path, "list\n  1: int");
}
