//! `show`, which runs the show program: the exact text it prints for each
//! node kind.
//!
//! These were al-lib's tests of the Rust `Database::show`. The show program
//! matched that code on the compiler and itself when it was deleted, and the
//! expected text here is unchanged.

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
    let op = db.insert_operation("+", &[a, b]).await?;
    assert_eq!(show(&db, op).await?, "(+ 1 2)");
    Ok(())
}

#[tokio::test]
async fn show_nested() -> Result<()> {
    // (+ (* 2 3) 1)
    let db = Database::open_in_memory().await?;
    let two = db.insert_literal(2).await?;
    let three = db.insert_literal(3).await?;
    let mul = db.insert_operation("*", &[two, three]).await?;
    let one = db.insert_literal(1).await?;
    let add = db.insert_operation("+", &[mul, one]).await?;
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
    // Operators show as stored, not as their Fennel spellings.
    let db = Database::open_in_memory().await?;
    let a = db.insert_literal(1).await?;
    let b = db.insert_literal(2).await?;
    for op in ["<", "==", "!=", "/"] {
        let id = db.insert_operation(op, &[a, b]).await?;
        assert_eq!(show(&db, id).await?, format!("({op} 1 2)"));
    }
    Ok(())
}

#[tokio::test]
async fn show_if() -> Result<()> {
    let db = Database::open_in_memory().await?;
    let a = db.insert_literal(1).await?;
    let b = db.insert_literal(2).await?;
    let cond = db.insert_operation("==", &[a, b]).await?;
    let then_val = db.insert_literal(42).await?;
    let else_val = db.insert_literal(0).await?;
    let if_node = db.insert_if(cond, then_val, else_val).await?;
    assert_eq!(show(&db, if_node).await?, "(if (== 1 2) 42 0)");
    Ok(())
}

#[tokio::test]
async fn show_variable() -> Result<()> {
    let db = Database::open_in_memory().await?;
    let id = db.insert_variable("compile-node").await?;
    assert_eq!(show(&db, id).await?, "compile-node");
    Ok(())
}

#[tokio::test]
async fn show_function() -> Result<()> {
    let db = Database::open_in_memory().await?;
    let x = db.insert_variable("x").await?;
    let y = db.insert_variable("y").await?;
    let sum = db.insert_operation("+", &[x, y]).await?;
    let f = db.insert_function(&["x", "y"], sum).await?;
    assert_eq!(show(&db, f).await?, "(fn [x y] (+ x y))");
    let one = db.insert_literal(1).await?;
    let thunk = db.insert_function(&[], one).await?;
    assert_eq!(show(&db, thunk).await?, "(fn [] 1)");
    Ok(())
}

#[tokio::test]
async fn show_call() -> Result<()> {
    let db = Database::open_in_memory().await?;
    let f = db.insert_variable("f").await?;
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
    let a = db.insert_variable("a").await?;
    let f = db.insert_function(&[], a).await?;
    let b = db.insert_variable("b").await?;
    let call = db.insert_call(b, &[]).await?;
    let id = db.insert_let(&[("a", one), ("b", f)], call).await?;
    assert_eq!(show(&db, id).await?, "(let [a 1 b (fn [] a)] (b))");
    Ok(())
}

#[tokio::test]
async fn show_strings() -> Result<()> {
    let db = Database::open_in_memory().await?;
    let a = db.insert_string("a\"b\\c\nd").await?;
    assert_eq!(show(&db, a).await?, r#""a\"b\\c\nd""#);
    let n = db.insert_literal(7).await?;
    let s = db.insert_string_operation("int->string", &[n]).await?;
    let cat = db.insert_string_operation("..", &[a, s]).await?;
    assert_eq!(
        show(&db, cat).await?,
        r#"(.. "a\"b\\c\nd" (int->string 7))"#
    );
    let q = db.insert_string_operation("string->fennel", &[a]).await?;
    assert_eq!(show(&db, q).await?, r#"(string->fennel "a\"b\\c\nd")"#);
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
        show(&db, db.insert_index(list, one).await?).await?,
        "(. [1 2] 1)"
    );
    assert_eq!(show(&db, db.insert_length(list).await?).await?, "(# [1 2])");
    assert_eq!(
        show(&db, db.insert_concat(list, list).await?).await?,
        "(++ [1 2] [1 2])"
    );
    let t = db.insert_variable("t").await?;
    let field = db.insert_field(t, "kind").await?;
    assert_eq!(show(&db, field).await?, "(. t :kind)");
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
