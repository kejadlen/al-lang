//! The export program (programs/export.al.fnl, compiled to export.fnl):
//! the layout `al export` writes, and that Fennel reads it as the tree.

use al_bootstrap::export::export;
use al_bootstrap::outline::outline;
use al_lib::db::Database;
use std::io::Write;
use std::process::{Command, Stdio};

type TestResult = Result<(), Box<dyn std::error::Error>>;

/// Load `src` with fennel and print the table as Lua-ish canonical text.
fn fennel_eval(src: &str, expr: &str) -> String {
    let script = format!("(local t {src})\n(print {expr})");
    let mut child = Command::new("fennel")
        .arg("-")
        .stdin(Stdio::piped())
        .stdout(Stdio::piped())
        .stderr(Stdio::piped())
        .spawn()
        .expect("fennel on PATH");
    child
        .stdin
        .take()
        .unwrap()
        .write_all(script.as_bytes())
        .unwrap();
    let out = child.wait_with_output().unwrap();
    assert!(
        out.status.success(),
        "fennel failed: {}",
        String::from_utf8_lossy(&out.stderr)
    );
    String::from_utf8(out.stdout).unwrap().trim().to_string()
}

#[tokio::test]
async fn export_int() -> TestResult {
    let db = Database::open_in_memory().await?;
    let id = db.insert_literal(-7).await?;
    let s = export(&db, id).await?;
    assert_eq!(s, "{:kind :int :value -7}");
    assert_eq!(fennel_eval(&s, "(.. t.kind \" \" t.value)"), "int -7");
    assert_eq!(fennel_eval(&s, "(tostring t.children)"), "nil");
    Ok(())
}

#[tokio::test]
async fn export_bool() -> TestResult {
    let db = Database::open_in_memory().await?;
    let t = db.insert_bool(true).await?;
    let f = db.insert_bool(false).await?;
    let st = export(&db, t).await?;
    let sf = export(&db, f).await?;
    assert_eq!(st, "{:kind :bool :value true}");
    assert_eq!(sf, "{:kind :bool :value false}");
    assert_eq!(fennel_eval(&sf, "(tostring t.value)"), "false");
    assert_eq!(fennel_eval(&sf, "(tostring t.children)"), "nil");
    Ok(())
}

#[tokio::test]
async fn export_operator_keeps_child_order() -> TestResult {
    let db = Database::open_in_memory().await?;
    let a = db.insert_literal(10).await?;
    let b = db.insert_literal(3).await?;
    let op = db.insert_op("-", &[a, b]).await?;
    let s = export(&db, op).await?;
    assert_eq!(
        fennel_eval(
            &s,
            "(.. t.kind (length t.children) (. t.children 1 :value) (. t.children 2 :value))"
        ),
        "-2103"
    );
    Ok(())
}

#[tokio::test]
async fn export_conditional_matches_design_example() -> TestResult {
    let db = Database::open_in_memory().await?;
    let one_a = db.insert_literal(1).await?;
    let one_b = db.insert_literal(1).await?;
    let eq = db.insert_op("=", &[one_a, one_b]).await?;
    let then = db.insert_literal(42).await?;
    let els = db.insert_literal(0).await?;
    let root = db.insert_if(eq, then, els).await?;
    let s = export(&db, root).await?;
    let expected = r#"{:kind :if :children [
{:kind "=" :children [
{:kind :int :value 1}
{:kind :int :value 1}
]}
{:kind :int :value 42}
{:kind :int :value 0}
]}"#;
    assert_eq!(s, expected);
    assert_eq!(
        fennel_eval(
            &s,
            "(.. t.kind (length t.children) (. t.children 1 :kind) (. t.children 2 :value) (. t.children 3 :value))"
        ),
        "if3=420"
    );
    Ok(())
}

#[tokio::test]
async fn export_sym() -> TestResult {
    let db = Database::open_in_memory().await?;
    let id = db.insert_sym("compile-node").await?;
    let s = export(&db, id).await?;
    assert_eq!(s, r#"{:kind :sym :name "compile-node"}"#);
    assert_eq!(
        fennel_eval(&s, "(.. t.kind \" \" t.name \" \" (tostring t.children))"),
        "sym compile-node nil"
    );
    Ok(())
}

#[tokio::test]
async fn export_fn() -> TestResult {
    let db = Database::open_in_memory().await?;
    let y = db.insert_sym("y").await?;
    let f = db.insert_fn(None, &["x", "y"], &[y]).await?;
    let s = export(&db, f).await?;
    assert_eq!(
        s,
        r#"{:kind :fn :params ["x" "y"] :children [
{:kind :sym :name "y"}
]}"#
    );
    assert_eq!(
        fennel_eval(
            &s,
            "(.. t.kind (length t.params) (. t.params 1) (. t.params 2) (length t.children) (. t.children 1 :name))"
        ),
        "fn2xy1y"
    );

    let one = db.insert_literal(1).await?;
    let thunk = db.insert_fn(Some("f"), &[], &[one]).await?;
    let s = export(&db, thunk).await?;
    assert!(
        s.starts_with("{:kind :fn :name \"f\" :params [] :children [\n"),
        "{s}"
    );
    assert_eq!(fennel_eval(&s, "(length t.params)"), "0");
    Ok(())
}

#[tokio::test]
async fn export_call() -> TestResult {
    let db = Database::open_in_memory().await?;
    let f = db.insert_sym("f").await?;
    let one = db.insert_literal(1).await?;
    let two = db.insert_literal(2).await?;
    let call = db.insert_call(f, &[one, two]).await?;
    let s = export(&db, call).await?;
    assert_eq!(
        s,
        r#"{:kind :call :children [
{:kind :sym :name "f"}
{:kind :int :value 1}
{:kind :int :value 2}
]}"#
    );
    assert_eq!(
        fennel_eval(
            &s,
            "(.. t.kind (length t.children) (. t.children 1 :name) (. t.children 3 :value))"
        ),
        "call3f2"
    );
    Ok(())
}

#[tokio::test]
async fn export_let() -> TestResult {
    let db = Database::open_in_memory().await?;
    let one = db.insert_literal(1).await?;
    let two = db.insert_literal(2).await?;
    let a = db.insert_sym("a").await?;
    let id = db.insert_let(&[("a", one), ("b", two)], &[a]).await?;
    let s = export(&db, id).await?;
    assert_eq!(
        s,
        r#"{:kind :let :names ["a" "b"] :children [
; a
{:kind :int :value 1}
; b
{:kind :int :value 2}
; in
{:kind :sym :name "a"}
]}"#
    );
    // Value i pairs with name i; the body follows the last value.
    assert_eq!(
        fennel_eval(
            &s,
            "(.. (. t.names 1) (. t.children 1 :value) (. t.names 2) (. t.children 2 :value) (. t.children (+ 1 (length t.names)) :kind))"
        ),
        "a1b2sym"
    );
    Ok(())
}

#[tokio::test]
async fn export_writes_the_smallest_integer_so_lua_reads_an_integer() -> TestResult {
    let db = Database::open_in_memory().await?;
    let id = db.insert_literal(i64::MIN).await?;
    let out = export(&db, id).await?;
    assert_eq!(out, "{:kind :int :value (- -9223372036854775807 1)}");
    assert_eq!(
        fennel_eval(&out, "(.. t.value \" \" (math.type t.value))"),
        "-9223372036854775808 integer"
    );
    Ok(())
}
#[tokio::test]
async fn export_string_round_trips() -> TestResult {
    let db = Database::open_in_memory().await?;
    for s in [
        "",
        "plain",
        "say \"hi\"",
        "a\\b",
        "l1\nl2",
        "\r\t\u{1}7",
        "caf\u{e9}",
    ] {
        let id = db.insert_string(s).await?;
        let out = export(&db, id).await?;
        assert!(out.starts_with("{:kind :str :value \""), "{out}");
        // Compare bytes so control characters and whitespace are exact.
        let bytes: Vec<String> = s.bytes().map(|b| b.to_string()).collect();
        assert_eq!(
            fennel_eval(
                &out,
                "(table.concat [(string.byte (.. t.value) 1 -1)] \",\")"
            ),
            bytes.join(","),
            "{s:?}"
        );
        assert_eq!(fennel_eval(&out, "(tostring t.children)"), "nil");
    }
    let id = db.insert_string("a\"b\\c\nd").await?;
    assert_eq!(
        export(&db, id).await?,
        r#"{:kind :str :value "a\"b\\c\nd"}"#
    );
    Ok(())
}

#[tokio::test]
async fn export_list_kinds() -> TestResult {
    let db = Database::open_in_memory().await?;
    let one = db.insert_literal(1).await?;
    let two = db.insert_literal(2).await?;
    let list = db.insert_list(&[one, two]).await?;
    let s = export(&db, list).await?;
    assert_eq!(
        s,
        "{:kind :list :children [\n{:kind :int :value 1}\n{:kind :int :value 2}\n]}"
    );
    assert_eq!(fennel_eval(&s, "(length t.children)"), "2");
    let empty = db.insert_list(&[]).await?;
    let s = export(&db, empty).await?;
    assert_eq!(s, "{:kind :list :children []}");
    assert_eq!(fennel_eval(&s, "(.. t.kind (length t.children))"), "list0");

    let index = db.insert_dot(list, &[one]).await?;
    let s = export(&db, index).await?;
    assert_eq!(
        fennel_eval(
            &s,
            "(.. t.kind (. t.children 1 :kind) (. t.children 2 :value))"
        ),
        ".list1"
    );
    let length = db.insert_length(list).await?;
    let s = export(&db, length).await?;
    assert_eq!(
        fennel_eval(&s, "(.. t.kind (length t.children))"),
        "length1"
    );
    let t = db.insert_sym("t").await?;
    let key = db.insert_string("children").await?;
    let field = db.insert_dot(t, &[key]).await?;
    let s = export(&db, field).await?;
    assert_eq!(
        fennel_eval(
            &s,
            "(.. t.kind (. t.children 1 :name) (. t.children 2 :value))"
        ),
        ".tchildren"
    );
    Ok(())
}

/// The lines `new` adds to `old`, sorted, or `None` when `new` drops or
/// changes a line of `old`, which is when `old` isn't a subsequence of
/// `new`.
fn added_lines<'a>(old: &str, new: &'a str) -> Option<Vec<&'a str>> {
    let mut old = old.lines().peekable();
    let mut added = Vec::new();
    for line in new.lines() {
        if old.peek() == Some(&line) {
            old.next();
        } else {
            added.push(line);
        }
    }
    added.sort_unstable();
    old.peek().is_none().then_some(added)
}

#[tokio::test]
async fn wrapping_a_node_only_adds_the_new_nodes_lines() -> TestResult {
    // (let [x (+ 1 2)] (f x (- 3 4))), wrapping (+ 1 2), (- 3 4), and
    // the call, in each of an if's three positions.
    let tree = r#"{:kind :let :names ["x"] :children [
; x
{:kind "+" :children [
{:kind :int :value 1}
{:kind :int :value 2}
]}
; in
{:kind :call :children [
{:kind :sym :name "f"}
{:kind :sym :name "x"}
{:kind :- :children [
{:kind :int :value 3}
{:kind :int :value 4}
]}
]}
]}"#;
    let new_lines = [
        "{:kind :if :children [",
        "{:kind :bool :value true}",
        "{:kind :int :value 0}",
        "]}",
    ];
    for target in [": +", ": -", ": call"] {
        for position in 0..3 {
            let db = Database::open_in_memory().await?;
            let root = db.import(tree).await.unwrap();
            assert_eq!(export(&db, root).await?, tree);
            let outline = outline(&db, root, None).await?;
            let line = outline.lines().find(|l| l.ends_with(target)).unwrap();
            let x: i64 = line.split_whitespace().next().unwrap().parse().unwrap();
            let [(parent, at)] = db.parents(x).await.unwrap()[..] else {
                panic!("{target} has one parent");
            };
            let mut children = vec![db.insert_bool(true).await?, db.insert_literal(0).await?];
            children.insert(position, x);
            let wrapper = db.insert_if(children[0], children[1], children[2]).await?;
            db.set_child(parent, at, wrapper).await.unwrap();

            let wrapped = export(&db, root).await?;
            let mut expected = new_lines.to_vec();
            expected.sort_unstable();
            assert_eq!(
                added_lines(tree, &wrapped),
                Some(expected),
                "{target} at {position}:\n{wrapped}"
            );
        }
    }
    Ok(())
}

/// `levels` nested one-element lists around an int.
fn nested_lists(levels: usize) -> String {
    let open = "{:kind :list :children [".repeat(levels);
    format!("{open}{{:kind :int :value 1}}{}", "]}".repeat(levels))
}

/// The deepest tree import reads, MAX_TREE_DEPTH levels, can be checked,
/// exported, and drawn.
#[tokio::test]
async fn the_programs_handle_the_deepest_tree_import_reads() -> TestResult {
    let levels = al_lib::load::MAX_TREE_DEPTH - 1;
    let src = nested_lists(levels);
    let data = al_lib::import::read(&src)?;
    al_bootstrap::check::check(&data)?;
    let db = Database::open_in_memory().await?;
    let root = db.insert(&data).await?;
    let exported = export(&db, root).await?;
    assert!(exported.ends_with(&format!("{{:kind :int :value 1}}{}", "\n]}".repeat(levels))));
    assert_eq!(outline(&db, root, None).await?.lines().count(), levels + 1);
    Ok(())
}

/// Export, import, and export again gives the same text for a tree of
/// every kind and every operator.
#[tokio::test]
async fn export_import_export_is_identical() -> TestResult {
    let tree = r#"{:kind :let :names ["t" "count-up"] :children [
      {:kind :table :keys ["" "kind" "k=v" "a\"b\n\001"] :children [{:kind :nil} {:kind :str :value "a\"b\n\t\127é"} {:kind :list :children [{:kind :int :value 1}]} {:kind :list :children []}]}
      {:kind :fn :name "count-up" :params ["n"] :children [{:kind :local :name "acc" :children [{:kind :int :value (- -9223372036854775807 1)}]} {:kind :do :children [{:kind "+" :children [{:kind :sym :name "n"} {:kind :int :value 9223372036854775807}]}]}]}
      {:kind :var :name "total" :children [{:kind :int :value -3}]}
      {:kind :each :names ["i" "v"] :children [{:kind :call :children [{:kind :sym :name "ipairs"} {:kind :sym :name "xs"}]} {:kind :set :children [{:kind :sym :name "total"} {:kind :bool :value false}]}]}
      {:kind :for :name "j" :children [{:kind :int :value 10} {:kind :int :value 1} {:kind :int :value -1} {:kind :set :children [{:kind "." :children [{:kind :sym :name "t"} {:kind :str :value "kind"}]} {:kind :sym :name "j"}]}]}
      {:kind :if :children [{:kind "=" :children [{:kind :sym :name "x"} {:kind :int :value 1}]} {:kind :str :value "one"} {:kind :not :children [{:kind :bool :value true}]}]}
      {:kind :call :children [{:kind :fn :params [] :children [{:kind :nil}]}]}
      {:kind :length :children [{:kind :sym :name "xs"}]}
      {:kind :table :keys [] :children []}
      {:kind :list :children [
        {:kind "-" :children [{:kind :int :value 1}]} {:kind "*" :children [{:kind :int :value 2} {:kind :int :value 3}]}
        {:kind "/" :children [{:kind :int :value 1} {:kind :int :value 2}]} {:kind "//" :children [{:kind :int :value 7} {:kind :int :value 2}]}
        {:kind "%" :children [{:kind :int :value 7} {:kind :int :value 2}]} {:kind ".." :children [{:kind :str :value "a"} {:kind :str :value "b"}]}
        {:kind "<" :children [{:kind :int :value 1} {:kind :int :value 2}]} {:kind ">" :children [{:kind :int :value 1} {:kind :int :value 2}]}
        {:kind "<=" :children [{:kind :int :value 1} {:kind :int :value 2}]} {:kind ">=" :children [{:kind :int :value 1} {:kind :int :value 2}]}
        {:kind :and :children [{:kind :bool :value true} {:kind :bool :value false}]} {:kind :or :children [{:kind :bool :value true} {:kind :bool :value false}]}
        {:kind :not= :children [{:kind :int :value 1} {:kind :int :value 2}]}]}
    ]}"#;
    let db = Database::open_in_memory().await?;
    let root = db.import(tree).await?;
    let exported = export(&db, root).await?;
    // A word is a keyword, and any other kind a quoted string.
    for op in al_lib::operator::ALL {
        let op = op.as_str();
        let kind = if op.bytes().all(|b| b.is_ascii_lowercase() || b == b'-') {
            format!(":{op}")
        } else {
            format!("\"{op}\"")
        };
        assert!(
            exported.contains(&format!("{{:kind {kind} :children [")),
            "{op}"
        );
    }
    let copy = Database::open_in_memory().await?;
    let again = copy.import(&exported).await?;
    assert_eq!(export(&copy, again).await?, exported);
    Ok(())
}
