//! `compile`, which runs the seed: the exact Fennel it emits for each node
//! kind, and what that Fennel evaluates to.
//!
//! These began as al-lib's tests of the Rust emitter, in Al's original
//! kinds. They now build the same programs from the Fennel-form kinds, so
//! the expected text is each program written as Fennel.

use std::process::Command;

use al_bootstrap::compile::{Error, Result, compile, compile_tree};
use al_lib::db::{Database, Error as DbError};

/// Runs Fennel source through `fennel --eval`, returning trimmed stdout
/// or the stderr on failure.
fn run_fennel(source: &str) -> std::result::Result<String, String> {
    let output = Command::new("fennel")
        .args(["--eval", source])
        .output()
        .expect("fennel must be on PATH (provided by the dev shell)");
    if output.status.success() {
        Ok(String::from_utf8(output.stdout).unwrap().trim().to_string())
    } else {
        Err(String::from_utf8_lossy(&output.stderr).into_owned())
    }
}

async fn run(db: &Database, id: i64) -> std::result::Result<String, String> {
    run_fennel(&compile(db, id).await.unwrap())
}

async fn binop(db: &Database, op: &str, a: i64, b: i64) -> i64 {
    let a = db.insert_literal(a).await.unwrap();
    let b = db.insert_literal(b).await.unwrap();
    db.insert_fennel_op(op, &[a, b]).await.unwrap()
}

#[tokio::test]
async fn compile_literal() -> Result<()> {
    let db = Database::open_in_memory().await?;
    let id = db.insert_literal(42).await?;
    assert_eq!(compile(&db, id).await?, "42");
    assert_eq!(run(&db, id).await, Ok("42".into()));
    Ok(())
}

#[tokio::test]
async fn compile_negative_literal() -> Result<()> {
    let db = Database::open_in_memory().await?;
    let id = db.insert_literal(-7).await?;
    assert_eq!(run(&db, id).await, Ok("-7".into()));
    Ok(())
}

#[tokio::test]
async fn compile_nonexistent_entity() -> Result<()> {
    // Errors reading the tree come from export, which al-lib tests.
    let db = Database::open_in_memory().await?;
    assert!(matches!(
        compile(&db, 999).await,
        Err(Error::Db(DbError::EntityNotFound(999)))
    ));
    Ok(())
}

#[tokio::test]
async fn compile_addition() -> Result<()> {
    let db = Database::open_in_memory().await?;
    let op = binop(&db, "+", 3, 4).await;
    assert_eq!(compile(&db, op).await?, "(+ 3 4)");
    assert_eq!(run(&db, op).await, Ok("7".into()));
    Ok(())
}

#[tokio::test]
async fn compile_subtraction() -> Result<()> {
    let db = Database::open_in_memory().await?;
    let op = binop(&db, "-", 10, 3).await;
    assert_eq!(run(&db, op).await, Ok("7".into()));
    Ok(())
}

#[tokio::test]
async fn compile_multiplication() -> Result<()> {
    let db = Database::open_in_memory().await?;
    let op = binop(&db, "*", 6, 7).await;
    assert_eq!(run(&db, op).await, Ok("42".into()));
    Ok(())
}

#[tokio::test]
async fn compile_division() -> Result<()> {
    // `/` is Lua's float division and `//` its floor division, each
    // written as it is.
    let db = Database::open_in_memory().await?;
    let op = binop(&db, "/", 10, 4).await;
    assert_eq!(compile(&db, op).await?, "(/ 10 4)");
    assert_eq!(run(&db, op).await, Ok("2.5".into()));
    let op = binop(&db, "//", 10, 3).await;
    assert_eq!(compile(&db, op).await?, "(// 10 3)");
    assert_eq!(run(&db, op).await, Ok("3".into()));
    Ok(())
}

#[tokio::test]
async fn compile_negative_floor_division_floors() -> Result<()> {
    let db = Database::open_in_memory().await?;
    let op = binop(&db, "//", -7, 2).await;
    assert_eq!(run(&db, op).await, Ok("-4".into()));
    Ok(())
}

#[tokio::test]
async fn compile_floor_division_by_zero() -> Result<()> {
    let db = Database::open_in_memory().await?;
    let op = binop(&db, "//", 10, 0).await;
    let err = run(&db, op).await.unwrap_err();
    assert!(err.contains("divide by zero"), "stderr: {err}");
    Ok(())
}

#[tokio::test]
async fn compile_nested_expression() -> Result<()> {
    // (+ (* 2 3) 1) = 7
    let db = Database::open_in_memory().await?;
    let mul = binop(&db, "*", 2, 3).await;
    let one = db.insert_literal(1).await?;
    let add = db.insert_fennel_op("+", &[mul, one]).await?;
    assert_eq!(compile(&db, add).await?, "(+ (* 2 3) 1)");
    assert_eq!(run(&db, add).await, Ok("7".into()));
    Ok(())
}

#[tokio::test]
async fn compile_bool_literals() -> Result<()> {
    let db = Database::open_in_memory().await?;
    let t = db.insert_bool(true).await?;
    let f = db.insert_bool(false).await?;
    assert_eq!(compile(&db, t).await?, "true");
    assert_eq!(compile(&db, f).await?, "false");
    assert_eq!(run(&db, t).await, Ok("true".into()));
    assert_eq!(run(&db, f).await, Ok("false".into()));
    Ok(())
}

#[tokio::test]
async fn compile_comparisons() -> Result<()> {
    let db = Database::open_in_memory().await?;
    let cases = [
        ("=", 5, 5, "true"),
        ("=", 5, 3, "false"),
        ("not=", 5, 3, "true"),
        ("<", 3, 5, "true"),
        (">", 5, 3, "true"),
        ("<=", 5, 5, "true"),
        (">=", 3, 5, "false"),
    ];
    for (op, a, b, expected) in cases {
        let id = binop(&db, op, a, b).await;
        assert_eq!(compile(&db, id).await?, format!("({op} {a} {b})"));
        assert_eq!(run(&db, id).await, Ok(expected.into()), "{op} {a} {b}");
    }
    Ok(())
}

#[tokio::test]
async fn compile_if_true_branch() -> Result<()> {
    let db = Database::open_in_memory().await?;
    let cond = db.insert_bool(true).await?;
    let t = db.insert_literal(42).await?;
    let e = db.insert_literal(0).await?;
    let id = db.insert_if(cond, t, e).await?;
    assert_eq!(compile(&db, id).await?, "(if true 42 0)");
    assert_eq!(run(&db, id).await, Ok("42".into()));
    Ok(())
}

#[tokio::test]
async fn compile_if_false_branch() -> Result<()> {
    let db = Database::open_in_memory().await?;
    let cond = db.insert_bool(false).await?;
    let t = db.insert_literal(42).await?;
    let e = db.insert_literal(0).await?;
    let id = db.insert_if(cond, t, e).await?;
    assert_eq!(run(&db, id).await, Ok("0".into()));
    Ok(())
}

#[tokio::test]
async fn compile_if_with_comparison_condition() -> Result<()> {
    // (if (< 3 5) (+ 10 20) 0) => 30
    let db = Database::open_in_memory().await?;
    let cond = binop(&db, "<", 3, 5).await;
    let then_val = binop(&db, "+", 10, 20).await;
    let else_val = db.insert_literal(0).await?;
    let id = db.insert_if(cond, then_val, else_val).await?;
    assert_eq!(compile(&db, id).await?, "(if (< 3 5) (+ 10 20) 0)");
    assert_eq!(run(&db, id).await, Ok("30".into()));
    Ok(())
}

/// `(fn fact [n] (if (< n 2) 1 (* n (fact (- n 1)))))`
async fn factorial(db: &Database) -> i64 {
    let n = db.insert_sym("n").await.unwrap();
    let two = db.insert_literal(2).await.unwrap();
    let small = db.insert_fennel_op("<", &[n, two]).await.unwrap();
    let one = db.insert_literal(1).await.unwrap();
    let fact = db.insert_sym("fact").await.unwrap();
    let one_b = db.insert_literal(1).await.unwrap();
    let n_minus_1 = db.insert_fennel_op("-", &[n, one_b]).await.unwrap();
    let rec = db.insert_call(fact, &[n_minus_1]).await.unwrap();
    let product = db.insert_fennel_op("*", &[n, rec]).await.unwrap();
    let body = db.insert_if(small, one, product).await.unwrap();
    db.insert_fennel_fn(Some("fact"), &["n"], &[body])
        .await
        .unwrap()
}

#[tokio::test]
async fn compile_symbol_as_written() -> Result<()> {
    let db = Database::open_in_memory().await?;
    let id = db.insert_sym("compile-node").await?;
    assert_eq!(compile(&db, id).await?, "compile-node");
    let id = db.insert_sym("table.insert").await?;
    assert_eq!(compile(&db, id).await?, "table.insert");
    Ok(())
}

#[tokio::test]
async fn compile_unbound_symbol_fails_in_fennel() -> Result<()> {
    let db = Database::open_in_memory().await?;
    let id = db.insert_sym("nowhere").await?;
    let err = run(&db, id).await.unwrap_err();
    assert!(err.contains("unknown identifier: nowhere"), "{err}");
    Ok(())
}

#[tokio::test]
async fn compile_function_call() -> Result<()> {
    // ((fn [x y] (- x y)) 10 3) => 7
    let db = Database::open_in_memory().await?;
    let x = db.insert_sym("x").await?;
    let y = db.insert_sym("y").await?;
    let sub = db.insert_fennel_op("-", &[x, y]).await?;
    let f = db.insert_fennel_fn(None, &["x", "y"], &[sub]).await?;
    let ten = db.insert_literal(10).await?;
    let three = db.insert_literal(3).await?;
    let call = db.insert_call(f, &[ten, three]).await?;
    assert_eq!(compile(&db, f).await?, "(fn [x y] (- x y))");
    assert_eq!(compile(&db, call).await?, "((fn [x y] (- x y)) 10 3)");
    assert_eq!(run(&db, call).await, Ok("7".into()));
    Ok(())
}

#[tokio::test]
async fn compile_zero_argument_function() -> Result<()> {
    // (let [k (fn [] 42)] (k)) => 42
    let db = Database::open_in_memory().await?;
    let forty_two = db.insert_literal(42).await?;
    let f = db.insert_fennel_fn(None, &[], &[forty_two]).await?;
    let k = db.insert_sym("k").await?;
    let call = db.insert_call(k, &[]).await?;
    let id = db.insert_fennel_let(&[("k", f)], &[call]).await?;
    assert_eq!(compile(&db, id).await?, "(let [k (fn [] 42)] (k))");
    assert_eq!(run(&db, id).await, Ok("42".into()));
    Ok(())
}

#[tokio::test]
async fn compile_callee_is_any_expression() -> Result<()> {
    // ((if false (fn [x] x) (fn [x] (* x 2))) 21) => 42
    let db = Database::open_in_memory().await?;
    let cond = db.insert_bool(false).await?;
    let x = db.insert_sym("x").await?;
    let identity = db.insert_fennel_fn(None, &["x"], &[x]).await?;
    let two = db.insert_literal(2).await?;
    let doubled = db.insert_fennel_op("*", &[x, two]).await?;
    let double = db.insert_fennel_fn(None, &["x"], &[doubled]).await?;
    let pick = db.insert_if(cond, identity, double).await?;
    let arg = db.insert_literal(21).await?;
    let call = db.insert_call(pick, &[arg]).await?;
    assert_eq!(run(&db, call).await, Ok("42".into()));
    Ok(())
}

#[tokio::test]
async fn compile_let_name_used_twice() -> Result<()> {
    // (let [x (+ 2 3)] (* x x)) => 25, with one sym node shared by both
    // operands.
    let db = Database::open_in_memory().await?;
    let value = binop(&db, "+", 2, 3).await;
    let x = db.insert_sym("x").await?;
    let square = db.insert_fennel_op("*", &[x, x]).await?;
    let id = db.insert_fennel_let(&[("x", value)], &[square]).await?;
    assert_eq!(compile(&db, id).await?, "(let [x (+ 2 3)] (* x x))");
    assert_eq!(run(&db, id).await, Ok("25".into()));
    Ok(())
}

#[tokio::test]
async fn compile_let_in_expression_position() -> Result<()> {
    // (+ 1 (let [x 2] x)) => 3
    let db = Database::open_in_memory().await?;
    let one = db.insert_literal(1).await?;
    let two = db.insert_literal(2).await?;
    let x = db.insert_sym("x").await?;
    let inner = db.insert_fennel_let(&[("x", two)], &[x]).await?;
    let sum = db.insert_fennel_op("+", &[one, inner]).await?;
    assert_eq!(run(&db, sum).await, Ok("3".into()));
    Ok(())
}

#[tokio::test]
async fn compile_recursive_factorial() -> Result<()> {
    // (let [fact (fn fact [n] ...)] (fact 10)): the fn's own name makes it
    // recursive.
    let db = Database::open_in_memory().await?;
    let f = factorial(&db).await;
    let fact = db.insert_sym("fact").await?;
    let ten = db.insert_literal(10).await?;
    let call = db.insert_call(fact, &[ten]).await?;
    let id = db.insert_fennel_let(&[("fact", f)], &[call]).await?;
    assert_eq!(run(&db, id).await, Ok("3628800".into()));
    Ok(())
}

#[tokio::test]
async fn compile_mutual_recursion_through_a_var() -> Result<()> {
    // (do (var odd nil)
    //     (fn even [n] (if (= n 0) true (odd (- n 1))))
    //     (set odd (fn [n] (if (= n 0) false (even (- n 1)))))
    //     (even 100001))
    // Deep enough to show the recursive calls are tail calls.
    let db = Database::open_in_memory().await?;
    let mut fns = Vec::new();
    for (base, other) in [(true, "odd"), (false, "even")] {
        let n = db.insert_sym("n").await?;
        let zero = db.insert_literal(0).await?;
        let is_zero = db.insert_fennel_op("=", &[n, zero]).await?;
        let base = db.insert_bool(base).await?;
        let one = db.insert_literal(1).await?;
        let pred = db.insert_fennel_op("-", &[n, one]).await?;
        let other = db.insert_sym(other).await?;
        let rec = db.insert_call(other, &[pred]).await?;
        let body = db.insert_if(is_zero, base, rec).await?;
        fns.push(body);
    }
    let nil = db.insert_nil().await?;
    let declare = db.insert_fennel_var("odd", nil).await?;
    let even = db.insert_fennel_fn(Some("even"), &["n"], &[fns[0]]).await?;
    let odd_fn = db.insert_fennel_fn(None, &["n"], &[fns[1]]).await?;
    let odd = db.insert_sym("odd").await?;
    let define = db.insert_set(odd, odd_fn).await?;
    let even_ref = db.insert_sym("even").await?;
    let big = db.insert_literal(100_001).await?;
    let call = db.insert_call(even_ref, &[big]).await?;
    let id = db.insert_do(&[declare, even, define, call]).await?;
    assert_eq!(run(&db, id).await, Ok("false".into()));
    Ok(())
}

#[tokio::test]
async fn compile_function_as_argument() -> Result<()> {
    // (let [twice (fn [f x] (f (f x)))
    //       inc (fn [n] (+ n 1))]
    //   (twice inc 5)) => 7
    let db = Database::open_in_memory().await?;
    let f = db.insert_sym("f").await?;
    let x = db.insert_sym("x").await?;
    let inner = db.insert_call(f, &[x]).await?;
    let outer = db.insert_call(f, &[inner]).await?;
    let twice = db.insert_fennel_fn(None, &["f", "x"], &[outer]).await?;
    let n = db.insert_sym("n").await?;
    let one = db.insert_literal(1).await?;
    let plus = db.insert_fennel_op("+", &[n, one]).await?;
    let inc = db.insert_fennel_fn(None, &["n"], &[plus]).await?;
    let twice_ref = db.insert_sym("twice").await?;
    let inc_ref = db.insert_sym("inc").await?;
    let five = db.insert_literal(5).await?;
    let call = db.insert_call(twice_ref, &[inc_ref, five]).await?;
    let id = db
        .insert_fennel_let(&[("twice", twice), ("inc", inc)], &[call])
        .await?;
    assert_eq!(run(&db, id).await, Ok("7".into()));
    Ok(())
}

#[tokio::test]
async fn compile_closure_captures_binding() -> Result<()> {
    // (let [add (fn [a] (fn [b] (+ a b)))] ((add 40) 2)) => 42
    let db = Database::open_in_memory().await?;
    let a = db.insert_sym("a").await?;
    let b = db.insert_sym("b").await?;
    let sum = db.insert_fennel_op("+", &[a, b]).await?;
    let inner = db.insert_fennel_fn(None, &["b"], &[sum]).await?;
    let add = db.insert_fennel_fn(None, &["a"], &[inner]).await?;
    let add_ref = db.insert_sym("add").await?;
    let forty = db.insert_literal(40).await?;
    let partial = db.insert_call(add_ref, &[forty]).await?;
    let two = db.insert_literal(2).await?;
    let call = db.insert_call(partial, &[two]).await?;
    let id = db.insert_fennel_let(&[("add", add)], &[call]).await?;
    assert_eq!(run(&db, id).await, Ok("42".into()));
    Ok(())
}

#[tokio::test]
async fn compile_inner_binding_shadows_outer() -> Result<()> {
    // (let [x 1] ((fn [x] x) 2)) => 2
    let db = Database::open_in_memory().await?;
    let one = db.insert_literal(1).await?;
    let x = db.insert_sym("x").await?;
    let identity = db.insert_fennel_fn(None, &["x"], &[x]).await?;
    let two = db.insert_literal(2).await?;
    let call = db.insert_call(identity, &[two]).await?;
    let id = db.insert_fennel_let(&[("x", one)], &[call]).await?;
    assert_eq!(run(&db, id).await, Ok("2".into()));
    Ok(())
}

/// Strings that need escaping: quotes, backslashes, newlines, other
/// control characters, digits after an escape, and non-ASCII.
const AWKWARD: [&str; 7] = [
    "",
    "plain",
    "say \"hi\"",
    "back\\slash \\n \\\"",
    "line1\nline2\n",
    "\r\t\u{1}7\u{7f}",
    "caf\u{e9} \u{2713}",
];

/// The bytes of the string a Fennel expression yields, as comma-joined
/// decimals, so tests compare exactly, whitespace and all.
fn bytes_of(src: &str) -> String {
    run_fennel(&format!("(table.concat [(string.byte {src} 1 -1)] \",\")")).unwrap()
}

fn byte_list(s: &str) -> String {
    s.bytes()
        .map(|b| b.to_string())
        .collect::<Vec<_>>()
        .join(",")
}

#[tokio::test]
async fn compile_string_literal_round_trips() -> Result<()> {
    let db = Database::open_in_memory().await?;
    for s in AWKWARD {
        let id = db.insert_string(s).await?;
        assert_eq!(bytes_of(&compile(&db, id).await?), byte_list(s), "{s:?}");
    }
    let id = db.insert_string("a\"b\\c\nd").await?;
    assert_eq!(compile(&db, id).await?, r#""a\"b\\c\nd""#);
    Ok(())
}

#[tokio::test]
async fn compile_string_concatenation() -> Result<()> {
    // (.. (.. "foo" ", ") "bar") => foo, bar
    let db = Database::open_in_memory().await?;
    let foo = db.insert_string("foo").await?;
    let comma = db.insert_string(", ").await?;
    let bar = db.insert_string("bar").await?;
    let left = db.insert_fennel_op("..", &[foo, comma]).await?;
    let all = db.insert_fennel_op("..", &[left, bar]).await?;
    assert_eq!(compile(&db, all).await?, r#"(.. (.. "foo" ", ") "bar")"#);
    assert_eq!(run(&db, all).await, Ok("foo, bar".into()));
    Ok(())
}

#[tokio::test]
async fn compile_string_equality() -> Result<()> {
    let db = Database::open_in_memory().await?;
    let a = db.insert_string("x\ny").await?;
    let same = db.insert_string("x\ny").await?;
    let other = db.insert_string("xy").await?;
    let eq = db.insert_fennel_op("=", &[a, same]).await?;
    let ne = db.insert_fennel_op("=", &[a, other]).await?;
    let neq = db.insert_fennel_op("not=", &[a, other]).await?;
    assert_eq!(run(&db, eq).await, Ok("true".into()));
    assert_eq!(run(&db, ne).await, Ok("false".into()));
    assert_eq!(run(&db, neq).await, Ok("true".into()));
    // Equality is on content, so a concatenation equals its literal.
    let x = db.insert_string("x").await?;
    let ynl = db.insert_string("\ny").await?;
    let cat = db.insert_fennel_op("..", &[x, ynl]).await?;
    let eq = db.insert_fennel_op("=", &[cat, a]).await?;
    assert_eq!(run(&db, eq).await, Ok("true".into()));
    Ok(())
}

#[tokio::test]
async fn compile_tostring_of_integers() -> Result<()> {
    // (.. "n=" (tostring -42)) => n=-42, with Lua's tostring reached by
    // name.
    let db = Database::open_in_memory().await?;
    let label = db.insert_string("n=").await?;
    let tostring = db.insert_sym("tostring").await?;
    for (n, text) in [(-42, "-42"), (0, "0"), (i64::MAX, "9223372036854775807")] {
        let n = db.insert_literal(n).await?;
        let s = db.insert_call(tostring, &[n]).await?;
        let cat = db.insert_fennel_op("..", &[label, s]).await?;
        assert_eq!(run(&db, cat).await, Ok(format!("n={text}")));
    }
    Ok(())
}

async fn list_of(db: &Database, values: &[i64]) -> i64 {
    let mut ids = Vec::new();
    for &v in values {
        ids.push(db.insert_literal(v).await.unwrap());
    }
    db.insert_list(&ids).await.unwrap()
}

#[tokio::test]
async fn compile_list_dot_and_length() -> Result<()> {
    let db = Database::open_in_memory().await?;
    let list = list_of(&db, &[10, 20, 30]).await;
    assert_eq!(compile(&db, list).await?, "[10 20 30]");
    let two = db.insert_literal(2).await?;
    let index = db.insert_dot(list, &[two]).await?;
    assert_eq!(compile(&db, index).await?, "(. [10 20 30] 2)");
    assert_eq!(run(&db, index).await, Ok("20".into()));
    let length = db.insert_length(list).await?;
    assert_eq!(compile(&db, length).await?, "(length [10 20 30])");
    assert_eq!(run(&db, length).await, Ok("3".into()));
    let empty = db.insert_list(&[]).await?;
    let length = db.insert_length(empty).await?;
    assert_eq!(run(&db, length).await, Ok("0".into()));
    Ok(())
}

#[tokio::test]
async fn compile_dot_reads_a_table_by_string_key() -> Result<()> {
    let db = Database::open_in_memory().await?;
    let t = db.insert_sym("t").await?;
    let key = db.insert_string("kind").await?;
    let field = db.insert_dot(t, &[key]).await?;
    let f = db.insert_fennel_fn(None, &["t"], &[field]).await?;
    assert_eq!(compile(&db, f).await?, "(fn [t] (. t \"kind\"))");
    let source = format!("({} {{:kind :int}})", compile(&db, f).await?);
    assert_eq!(run_fennel(&source), Ok("int".into()));
    Ok(())
}

#[test]
fn compile_tree_reports_fennel_errors() {
    // Not a tree: Fennel fails to parse the program, and its message comes
    // back.
    let Err(Error::Fennel(_, err)) = compile_tree("{:kind") else {
        panic!("expected a Fennel error");
    };
    assert!(err.contains("Parse error"), "{err}");
}
