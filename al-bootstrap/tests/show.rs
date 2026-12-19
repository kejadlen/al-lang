//! `show`, which runs the show program: the exact text it prints for each
//! node kind.
//!
//! These began as al-lib's tests of the Rust `Database::show`, in Al's
//! original kinds. They now build the same trees from the Fennel-form
//! kinds, which show as the Fennel they compile to.

use al_bootstrap::show::{Error, Result, show, show_tree};
use al_lib::db::{Database, Error as DbError};

#[tokio::test]
async fn show_literal() -> Result<()> {
    let db = Database::open_in_memory().await?;
    let id = db.insert_literal(42).await?;
    assert_eq!(show(&db, id).await?, "42");
    let negative = db.insert_literal(-7).await?;
    assert_eq!(show(&db, negative).await?, "-7");
    Ok(())
}

#[tokio::test]
async fn show_operation() -> Result<()> {
    let db = Database::open_in_memory().await?;
    let a = db.insert_literal(1).await?;
    let b = db.insert_literal(2).await?;
    let op = db.insert_fennel_op("+", &[a, b]).await?;
    assert_eq!(show(&db, op).await?, "(+ 1 2)");
    Ok(())
}

#[tokio::test]
async fn show_nested() -> Result<()> {
    // (+ (* 2 3) 1)
    let db = Database::open_in_memory().await?;
    let two = db.insert_literal(2).await?;
    let three = db.insert_literal(3).await?;
    let mul = db.insert_fennel_op("*", &[two, three]).await?;
    let one = db.insert_literal(1).await?;
    let add = db.insert_fennel_op("+", &[mul, one]).await?;
    assert_eq!(show(&db, add).await?, "(+ (* 2 3) 1)");
    Ok(())
}

#[tokio::test]
async fn show_nonexistent_entity() -> Result<()> {
    // Errors reading the tree come from export, which al-lib tests,
    // including an entity with no component.
    let db = Database::open_in_memory().await?;
    assert!(matches!(
        show(&db, 999).await,
        Err(Error::Db(DbError::EntityNotFound(999)))
    ));
    Ok(())
}

#[tokio::test]
async fn show_bool() -> Result<()> {
    let db = Database::open_in_memory().await?;
    let t = db.insert_bool(true).await?;
    assert_eq!(show(&db, t).await?, "true");
    let f = db.insert_bool(false).await?;
    assert_eq!(show(&db, f).await?, "false");
    Ok(())
}

#[tokio::test]
async fn show_comparison() -> Result<()> {
    // Operators show as Fennel spells them, which is how they are stored.
    let db = Database::open_in_memory().await?;
    let a = db.insert_literal(1).await?;
    let b = db.insert_literal(2).await?;
    for op in ["<", "=", "not=", "/", "//"] {
        let id = db.insert_fennel_op(op, &[a, b]).await?;
        assert_eq!(show(&db, id).await?, format!("({op} 1 2)"));
    }
    Ok(())
}

#[tokio::test]
async fn show_if() -> Result<()> {
    let db = Database::open_in_memory().await?;
    let a = db.insert_literal(1).await?;
    let b = db.insert_literal(2).await?;
    let cond = db.insert_fennel_op("=", &[a, b]).await?;
    let then_val = db.insert_literal(42).await?;
    let else_val = db.insert_literal(0).await?;
    let if_node = db.insert_if(cond, then_val, else_val).await?;
    assert_eq!(show(&db, if_node).await?, "(if (= 1 2) 42 0)");
    Ok(())
}

#[tokio::test]
async fn show_symbol() -> Result<()> {
    let db = Database::open_in_memory().await?;
    let id = db.insert_sym("compile-node").await?;
    assert_eq!(show(&db, id).await?, "compile-node");
    let id = db.insert_sym("table.insert").await?;
    assert_eq!(show(&db, id).await?, "table.insert");
    Ok(())
}

#[tokio::test]
async fn show_function() -> Result<()> {
    let db = Database::open_in_memory().await?;
    let x = db.insert_sym("x").await?;
    let y = db.insert_sym("y").await?;
    let sum = db.insert_fennel_op("+", &[x, y]).await?;
    let f = db.insert_fennel_fn(None, &["x", "y"], &[sum]).await?;
    assert_eq!(show(&db, f).await?, "(fn [x y] (+ x y))");
    let one = db.insert_literal(1).await?;
    let thunk = db.insert_fennel_fn(None, &[], &[one]).await?;
    assert_eq!(show(&db, thunk).await?, "(fn [] 1)");
    let named = db.insert_fennel_fn(Some("k"), &[], &[one]).await?;
    assert_eq!(show(&db, named).await?, "(fn k [] 1)");
    Ok(())
}

#[tokio::test]
async fn show_call() -> Result<()> {
    let db = Database::open_in_memory().await?;
    let f = db.insert_sym("f").await?;
    let one = db.insert_literal(1).await?;
    let t = db.insert_bool(true).await?;
    let call = db.insert_call(f, &[one, t]).await?;
    assert_eq!(show(&db, call).await?, "(f 1 true)");
    let nullary = db.insert_call(f, &[]).await?;
    assert_eq!(show(&db, nullary).await?, "(f)");
    Ok(())
}

#[tokio::test]
async fn show_let() -> Result<()> {
    let db = Database::open_in_memory().await?;
    let one = db.insert_literal(1).await?;
    let a = db.insert_sym("a").await?;
    let f = db.insert_fennel_fn(None, &[], &[a]).await?;
    let b = db.insert_sym("b").await?;
    let call = db.insert_call(b, &[]).await?;
    let id = db
        .insert_fennel_let(&[("a", one), ("b", f)], &[call])
        .await?;
    assert_eq!(show(&db, id).await?, "(let [a 1 b (fn [] a)] (b))");
    Ok(())
}

#[tokio::test]
async fn show_strings() -> Result<()> {
    let db = Database::open_in_memory().await?;
    let a = db.insert_string("a\"b\\c\nd").await?;
    assert_eq!(show(&db, a).await?, r#""a\"b\\c\nd""#);
    let n = db.insert_literal(7).await?;
    let tostring = db.insert_sym("tostring").await?;
    let s = db.insert_call(tostring, &[n]).await?;
    let cat = db.insert_fennel_op("..", &[a, s]).await?;
    assert_eq!(show(&db, cat).await?, r#"(.. "a\"b\\c\nd" (tostring 7))"#);
    Ok(())
}

#[tokio::test]
async fn show_escapes_strings_like_fennel_string() -> Result<()> {
    // Other control characters get decimal escapes, and non-ASCII passes
    // through, as al_lib::strings::fennel_string does.
    let db = Database::open_in_memory().await?;
    for text in ["", "\r\t\u{1}7\u{7f}", "caf\u{e9}"] {
        let id = db.insert_string(text).await?;
        assert_eq!(
            show(&db, id).await?,
            al_lib::strings::fennel_string(text),
            "{text:?}"
        );
    }
    Ok(())
}

#[tokio::test]
async fn show_list_kinds() -> Result<()> {
    let db = Database::open_in_memory().await?;
    let one = db.insert_literal(1).await?;
    let two = db.insert_literal(2).await?;
    let list = db.insert_list(&[one, two]).await?;
    assert_eq!(show(&db, list).await?, "[1 2]");
    assert_eq!(show(&db, db.insert_list(&[]).await?).await?, "[]");
    assert_eq!(
        show(&db, db.insert_dot(list, &[one]).await?).await?,
        "(. [1 2] 1)"
    );
    assert_eq!(show(&db, db.insert_length(list).await?).await?, "(# [1 2])");
    let t = db.insert_sym("t").await?;
    let key = db.insert_string("kind").await?;
    let field = db.insert_dot(t, &[key]).await?;
    assert_eq!(show(&db, field).await?, r#"(. t "kind")"#);
    Ok(())
}

#[test]
fn unknown_kinds_show_as_a_marker() {
    // Only a tree from outside the store can have one, since export fails
    // on a node it can't read. The rest of the tree still shows.
    assert_eq!(
        show_tree("{:kind :bogus}").unwrap(),
        r#"(unknown-node-kind "bogus")"#
    );
    assert_eq!(
        show_tree("{:kind :list :children [{:kind :int :value 1} {:kind :frob}]}").unwrap(),
        r#"[1 (unknown-node-kind "frob")]"#
    );
}

#[test]
fn show_tree_reports_fennel_errors() {
    // Not a tree: Fennel fails to parse the program, and its message comes
    // back.
    let Err(Error::Fennel(program, err)) = show_tree("{:kind") else {
        panic!("expected a Fennel error");
    };
    assert_eq!(program, "the show program");
    assert!(err.contains("Parse error"), "{err}");
}
