//! A tree of Al nodes held in memory, and the constructors that build one.
//!
//! The compiler program is written as calls to these constructors, so its
//! source reads close to `al show` output. [`Expr::insert`] then stores the
//! tree through the al-lib insert API, one node at a time and children first,
//! exactly as a sequence of `al insert-*` commands would.

use al_lib::db::{Database, Result};

#[derive(Debug, Clone, PartialEq, Eq)]
pub enum Expr {
    Int(i64),
    Bool(bool),
    Op(String, Vec<Expr>),
    If(Box<[Expr; 3]>),
    Fn(Vec<String>, Box<Expr>),
    Var(String),
    Call(Box<Expr>, Vec<Expr>),
    Let(Vec<(String, Expr)>, Box<Expr>),
    Str(String),
    StrOp(String, Vec<Expr>),
    List(Vec<Expr>),
    Index(Box<[Expr; 2]>),
    Length(Box<Expr>),
    Concat(Box<[Expr; 2]>),
    Field(Box<Expr>, String),
}

impl Expr {
    /// Inserts this tree into `db` and returns the root's entity ID.
    pub async fn insert(&self, db: &Database) -> Result<i64> {
        match self {
            Expr::Int(value) => db.insert_literal(*value).await,
            Expr::Bool(value) => db.insert_bool(*value).await,
            Expr::Op(op, operands) => {
                db.insert_operation(op, &insert_all(db, operands).await?)
                    .await
            }
            Expr::If(branches) => {
                let [c, t, e] = insert_array(db, branches).await?;
                db.insert_if(c, t, e).await
            }
            Expr::Fn(params, body) => {
                let body = Box::pin(body.insert(db)).await?;
                let params: Vec<&str> = params.iter().map(String::as_str).collect();
                db.insert_function(&params, body).await
            }
            Expr::Var(name) => db.insert_variable(name).await,
            Expr::Call(callee, args) => {
                let callee = Box::pin(callee.insert(db)).await?;
                db.insert_call(callee, &insert_all(db, args).await?).await
            }
            Expr::Let(bindings, body) => {
                let mut ids = Vec::with_capacity(bindings.len());
                for (name, value) in bindings {
                    ids.push((name.as_str(), Box::pin(value.insert(db)).await?));
                }
                let body = Box::pin(body.insert(db)).await?;
                db.insert_let(&ids, body).await
            }
            Expr::Str(value) => db.insert_string(value).await,
            Expr::StrOp(op, operands) => {
                db.insert_string_operation(op, &insert_all(db, operands).await?)
                    .await
            }
            Expr::List(elements) => db.insert_list(&insert_all(db, elements).await?).await,
            Expr::Index(pair) => {
                let [list, index] = insert_array(db, pair).await?;
                db.insert_index(list, index).await
            }
            Expr::Length(list) => {
                let list = Box::pin(list.insert(db)).await?;
                db.insert_length(list).await
            }
            Expr::Concat(pair) => {
                let [left, right] = insert_array(db, pair).await?;
                db.insert_concat(left, right).await
            }
            Expr::Field(table, name) => {
                let table = Box::pin(table.insert(db)).await?;
                db.insert_field(table, name).await
            }
        }
    }
}

async fn insert_all(db: &Database, exprs: &[Expr]) -> Result<Vec<i64>> {
    let mut ids = Vec::with_capacity(exprs.len());
    for expr in exprs {
        ids.push(Box::pin(expr.insert(db)).await?);
    }
    Ok(ids)
}

async fn insert_array<const N: usize>(db: &Database, exprs: &[Expr; N]) -> Result<[i64; N]> {
    let ids = insert_all(db, exprs).await?;
    Ok(ids.try_into().expect("one ID per expression"))
}

/// An integer literal.
pub fn int(value: i64) -> Expr {
    Expr::Int(value)
}

/// A boolean literal.
pub fn boolean(value: bool) -> Expr {
    Expr::Bool(value)
}

/// A string literal.
pub fn string(value: &str) -> Expr {
    Expr::Str(value.to_string())
}

/// A reference to a variable.
pub fn var(name: &str) -> Expr {
    Expr::Var(name.to_string())
}

/// `(op a b)` for an arithmetic or comparison operator such as `+` or `==`.
pub fn op(op: &str, a: Expr, b: Expr) -> Expr {
    Expr::Op(op.to_string(), vec![a, b])
}

/// `(if condition then else)`.
pub fn if_(condition: Expr, then_branch: Expr, else_branch: Expr) -> Expr {
    Expr::If(Box::new([condition, then_branch, else_branch]))
}

/// `(fn [params...] body)`.
pub fn func(params: &[&str], body: Expr) -> Expr {
    Expr::Fn(
        params.iter().map(|p| p.to_string()).collect(),
        Box::new(body),
    )
}

/// `(callee args...)`.
pub fn call(callee: Expr, args: Vec<Expr>) -> Expr {
    Expr::Call(Box::new(callee), args)
}

/// `(name args...)`: a call to the function bound to `name`.
pub fn app(name: &str, args: Vec<Expr>) -> Expr {
    call(var(name), args)
}

/// `(let [name value ...] body)`, recursive like every Al let.
pub fn let_(bindings: Vec<(&str, Expr)>, body: Expr) -> Expr {
    Expr::Let(
        bindings
            .into_iter()
            .map(|(name, value)| (name.to_string(), value))
            .collect(),
        Box::new(body),
    )
}

/// `(.. a b)`.
pub fn str_cat(a: Expr, b: Expr) -> Expr {
    Expr::StrOp("..".to_string(), vec![a, b])
}

/// `(int->string n)`.
pub fn int_to_string(n: Expr) -> Expr {
    Expr::StrOp("int->string".to_string(), vec![n])
}

/// `(string->fennel s)`.
pub fn string_to_fennel(s: Expr) -> Expr {
    Expr::StrOp("string->fennel".to_string(), vec![s])
}

/// `[elements...]`.
pub fn list(elements: Vec<Expr>) -> Expr {
    Expr::List(elements)
}

/// `(. list index)`, 1-based.
pub fn index(list: Expr, index: Expr) -> Expr {
    Expr::Index(Box::new([list, index]))
}

/// `(# list)`.
pub fn length(list: Expr) -> Expr {
    Expr::Length(Box::new(list))
}

/// `(++ left right)`.
pub fn concat(left: Expr, right: Expr) -> Expr {
    Expr::Concat(Box::new([left, right]))
}

/// `(. table :name)`.
pub fn field(table: Expr, name: &str) -> Expr {
    Expr::Field(Box::new(table), name.to_string())
}
