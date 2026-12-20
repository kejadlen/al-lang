//! Read an `al export` file back into the store.
//!
//! [`read`] turns the text into plain data (tables, sequences, strings,
//! integers, booleans) and refuses anything else, so the text it accepts is
//! safe to hand to Fennel. `al import` runs in the Al CLI now; this module
//! remains as the program tests' way to build trees, until they move to
//! Fennel. The checker (`al-bootstrap/programs/check.al.fnl`) holds the
//! rules for a valid tree, and [`Database::insert`] doesn't check them, so
//! insert only trees that passed it. This module knows only enough of the
//! format to insert one, and calls anything else a [`Error::MalformedTree`].
//!
//! The reader accepts the subset of Fennel that the format needs, in any
//! layout: `{}` tables with string keys (`:kind` or `"kind"`), `[]`
//! sequences, double-quoted strings with Lua's escapes, `:keyword` strings
//! of symbol characters, decimal integers (and `(- -9223372036854775807 1)`
//! for the smallest), `true`, `false`, and `;` comments. Fennel itself
//! reads the same text to the same value. A table can't repeat a key, since
//! the Lua table Fennel makes of it would keep only one.

use crate::db::{self, Database};
use crate::operator::Operator;
use crate::symbol::Symbol;

/// Deeper nesting of tables and sequences is rejected. A node's children sit
/// two levels below it, inside `:children`, so this allows trees
/// [`crate::load::MAX_TREE_DEPTH`] nodes deep, the most the Al programs can
/// be handed; the compiler is about 30.
const MAX_DEPTH: usize = 2 * crate::load::MAX_TREE_DEPTH - 1;

#[derive(Debug, thiserror::Error)]
pub enum Error {
    #[error("{0}")]
    Syntax(String),
    /// A tree that doesn't fit the export format, which the checker would
    /// have refused.
    #[error("malformed tree: {0}")]
    MalformedTree(String),
    #[error(transparent)]
    Db(#[from] db::Error),
}

pub type Result<T> = std::result::Result<T, Error>;

/// The text of an export file and the data [`read`] read from it. Only
/// [`read`] makes one, so its text is always plain data.
pub struct Data {
    src: String,
    datum: Datum,
}

impl Data {
    /// The text that was read.
    pub fn source(&self) -> &str {
        &self.src
    }
}

/// Reads the tree in `src` as plain data, without checking it.
pub fn read(src: &str) -> Result<Data> {
    let mut reader = Reader { src, pos: 0 };
    let datum = reader.datum(0).map_err(Error::Syntax)?;
    reader.skip_space();
    if reader.pos < src.len() {
        return Err(Error::Syntax(
            "unexpected text after the tree: a file holds one tree".to_string(),
        ));
    }
    Ok(Data {
        src: src.to_string(),
        datum,
    })
}

/// One node read from an export, with its children.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Tree {
    pub kind: Kind,
    pub children: Vec<Tree>,
}

/// A node's kind and the fields that aren't children.
#[derive(Debug, Clone, PartialEq, Eq)]
pub enum Kind {
    Int(i64),
    Bool(bool),
    Str(String),
    If,
    Call,
    List,
    Length,
    Nil,
    Sym(Symbol),
    Fn {
        name: Option<Symbol>,
        params: Vec<Symbol>,
    },
    Let(Vec<Symbol>),
    Do,
    Local(Symbol),
    Var(Symbol),
    Set,
    Each(Vec<Symbol>),
    For(Symbol),
    Table(Vec<String>),
    Dot,
    Operator(Operator),
}

impl Kind {
    /// The kind's `:kind` in the export.
    pub fn name(&self) -> &'static str {
        match self {
            Kind::Int(_) => "int",
            Kind::Bool(_) => "bool",
            Kind::Str(_) => "str",
            Kind::If => "if",
            Kind::Call => "call",
            Kind::List => "list",
            Kind::Length => "length",
            Kind::Nil => "nil",
            Kind::Sym(_) => "sym",
            Kind::Fn { .. } => "fn",
            Kind::Let(_) => "let",
            Kind::Do => "do",
            Kind::Local(_) => "local",
            Kind::Var(_) => "var",
            Kind::Set => "set",
            Kind::Each(_) => "each",
            Kind::For(_) => "for",
            Kind::Table(_) => "table",
            Kind::Dot => ".",
            Kind::Operator(op) => op.as_str(),
        }
    }
}

impl Database {
    /// Inserts the tree in `data` and returns the root's entity ID. Nodes
    /// are inserted children first, left to right, as the `al insert-*`
    /// commands would build them, so exporting the root gives back the
    /// text exactly when it came from `al export`.
    ///
    /// The tree should have passed the checker. One that doesn't fit the
    /// export format fails, with nothing inserted when the problem is in
    /// its fields; a node the store refuses can leave the nodes inserted
    /// before it.
    pub async fn insert(&self, data: &Data) -> Result<i64> {
        let tree = convert(&data.datum).map_err(Error::MalformedTree)?;
        self.insert_tree(&tree).await
    }

    /// [`read`] then [`Database::insert`], without the checker: for a
    /// tree that came from `al export` or [`Database::load`].
    pub async fn import(&self, src: &str) -> Result<i64> {
        self.insert(&read(src)?).await
    }

    /// Inserts in post-order with an explicit stack rather than by async
    /// recursion, whose deep poll frames overflow a 2 MB stack about 50
    /// levels down in a debug build.
    async fn insert_tree(&self, tree: &Tree) -> Result<i64> {
        let mut order = Vec::new();
        let mut pending = vec![(tree, false)];
        while let Some((node, children_queued)) = pending.pop() {
            if children_queued {
                order.push(node);
            } else {
                pending.push((node, true));
                pending.extend(node.children.iter().rev().map(|child| (child, false)));
            }
        }
        // Each node pops its children's IDs and pushes its own.
        let mut ids: Vec<i64> = Vec::new();
        for node in order {
            let children = ids.split_off(ids.len() - node.children.len());
            ids.push(self.insert_node(&node.kind, &children).await?);
        }
        Ok(ids[0])
    }

    async fn insert_node(&self, kind: &Kind, ids: &[i64]) -> Result<i64> {
        let wrong = || {
            Error::MalformedTree(format!(
                "a :{} node has the wrong number of children",
                kind.name()
            ))
        };
        Ok(match (kind, ids) {
            (Kind::Int(v), []) => self.insert_literal(*v).await?,
            (Kind::Bool(v), []) => self.insert_bool(*v).await?,
            (Kind::Str(v), []) => self.insert_string(v).await?,
            (Kind::Nil, []) => self.insert_nil().await?,
            (Kind::Sym(name), []) => self.insert_sym(name.as_str()).await?,
            (Kind::If, _) => self.insert_if_branches(ids).await?,
            (Kind::Call, [callee, args @ ..]) => self.insert_call(*callee, args).await?,
            (Kind::List, _) => self.insert_list(ids).await?,
            (Kind::Length, [list]) => self.insert_length(*list).await?,
            (Kind::Fn { name, params }, _) => {
                let params: Vec<&str> = params.iter().map(Symbol::as_str).collect();
                self.insert_fn(name.as_ref().map(Symbol::as_str), &params, ids)
                    .await?
            }
            (Kind::Let(names), _) if ids.len() >= names.len() => {
                let bindings: Vec<(&str, i64)> = names
                    .iter()
                    .map(Symbol::as_str)
                    .zip(ids.iter().copied())
                    .collect();
                self.insert_let(&bindings, &ids[names.len()..]).await?
            }
            (Kind::Do, _) => self.insert_do(ids).await?,
            (Kind::Local(name), [value]) => self.insert_local(name.as_str(), *value).await?,
            (Kind::Var(name), [value]) => self.insert_var(name.as_str(), *value).await?,
            (Kind::Set, [target, value]) => self.insert_set(*target, *value).await?,
            (Kind::Each(names), [iterator, body @ ..]) => {
                let names: Vec<&str> = names.iter().map(Symbol::as_str).collect();
                self.insert_each(&names, *iterator, body).await?
            }
            (Kind::For(name), [start, stop, step, body @ ..]) => {
                self.insert_for(name.as_str(), *start, *stop, *step, body)
                    .await?
            }
            (Kind::Table(keys), _) if ids.len() == keys.len() => {
                let entries: Vec<(&str, i64)> = keys
                    .iter()
                    .map(String::as_str)
                    .zip(ids.iter().copied())
                    .collect();
                self.insert_table(&entries).await?
            }
            (Kind::Dot, [table, keys @ ..]) => self.insert_dot(*table, keys).await?,
            (Kind::Operator(op), _) => self.insert_op(op.as_str(), ids).await?,
            _ => return Err(wrong()),
        })
    }
}

/// Generic data as the reader sees it, before it means a node.
#[derive(Debug)]
enum Datum {
    Int(i64),
    Bool(bool),
    Str(String),
    Seq(Vec<Datum>),
    Table(Vec<(String, Datum)>),
}

impl Datum {
    fn describe(&self) -> &'static str {
        match self {
            Datum::Int(_) => "an integer",
            Datum::Bool(_) => "a boolean",
            Datum::Str(_) => "a string",
            Datum::Seq(_) => "a sequence",
            Datum::Table(_) => "a table",
        }
    }
}

type Read<T> = std::result::Result<T, String>;

struct Reader<'a> {
    src: &'a str,
    pos: usize,
}

fn is_delimiter(c: char) -> bool {
    c.is_whitespace() || "()[]{}\";".contains(c)
}

/// The characters a `:keyword` may have after its `:`: those of a symbol,
/// and `.`. Fennel reads some other characters, such as `,` and `'`, as the
/// start of another form, so allowing them would let Fennel read a file
/// differently from this reader.
fn is_keyword_char(c: char) -> bool {
    c.is_ascii_alphanumeric() || "_-!?*+<>=/%.".contains(c)
}

impl Reader<'_> {
    fn peek(&self) -> Option<char> {
        self.src[self.pos..].chars().next()
    }

    fn bump(&mut self) -> Option<char> {
        let c = self.peek()?;
        self.pos += c.len_utf8();
        Some(c)
    }

    /// Skips whitespace and `;` comments.
    fn skip_space(&mut self) {
        while let Some(c) = self.peek() {
            if c == ';' {
                while self.peek().is_some_and(|c| c != '\n') {
                    self.bump();
                }
            } else if c.is_whitespace() {
                self.bump();
            } else {
                break;
            }
        }
    }

    fn datum(&mut self, depth: usize) -> Read<Datum> {
        self.skip_space();
        if depth > MAX_DEPTH && matches!(self.peek(), Some('{' | '[')) {
            return Err(format!(
                "tables and sequences nest more than {MAX_DEPTH} deep"
            ));
        }
        Ok(match self.peek() {
            None => return Err("unexpected end of file: expected a value".to_string()),
            Some('{') => {
                self.bump();
                let mut entries: Vec<(String, Datum)> = Vec::new();
                while let Some(key) = self.item('{', '}', depth)? {
                    let Datum::Str(key) = key else {
                        return Err(format!(
                            "table keys must be strings such as :kind, not {}",
                            key.describe()
                        ));
                    };
                    let Some(value) = self.item('{', '}', depth)? else {
                        return Err(format!("the key :{key} has no value after it"));
                    };
                    if entries.iter().any(|(seen, _)| *seen == key) {
                        return Err(format!("duplicate key :{key}"));
                    }
                    entries.push((key, value));
                }
                Datum::Table(entries)
            }
            Some('[') => {
                self.bump();
                let mut items = Vec::new();
                while let Some(item) = self.item('[', ']', depth)? {
                    items.push(item);
                }
                Datum::Seq(items)
            }
            Some('"') => Datum::Str(self.string()?),
            Some('(') => self.min_int()?,
            Some(c @ (']' | '}' | ')')) => return Err(format!("unexpected `{c}`")),
            Some(_) => self.atom()?,
        })
    }

    /// Reads the next element of a table or sequence, or `None` at `close`.
    fn item(&mut self, open: char, close: char, depth: usize) -> Read<Option<Datum>> {
        self.skip_space();
        match self.peek() {
            None => Err(format!("a `{open}` is never closed")),
            Some(c) if c == close => {
                self.bump();
                Ok(None)
            }
            Some(_) => self.datum(depth + 1).map(Some),
        }
    }

    /// Reads a double-quoted string, decoding the escapes Lua accepts.
    fn string(&mut self) -> Read<String> {
        const UNCLOSED: &str = "a string is never closed";
        self.bump();
        let mut bytes = Vec::new();
        loop {
            match self.bump() {
                None => return Err(UNCLOSED.to_string()),
                Some('"') => break,
                Some('\\') => {
                    let Some(c) = self.bump() else {
                        return Err(UNCLOSED.to_string());
                    };
                    let simple = match c {
                        'a' => Some(7),
                        'b' => Some(8),
                        'f' => Some(12),
                        'n' | '\n' => Some(b'\n'),
                        'r' => Some(b'\r'),
                        't' => Some(b'\t'),
                        'v' => Some(11),
                        '\\' => Some(b'\\'),
                        '"' => Some(b'"'),
                        '\'' => Some(b'\''),
                        _ => None,
                    };
                    if let Some(b) = simple {
                        bytes.push(b);
                    } else if c.is_ascii_digit() {
                        let mut value = c.to_digit(10).unwrap();
                        for _ in 0..2 {
                            match self.peek().and_then(|d| d.to_digit(10)) {
                                Some(d) => {
                                    self.bump();
                                    value = value * 10 + d;
                                }
                                None => break,
                            }
                        }
                        let Ok(b) = u8::try_from(value) else {
                            return Err(format!("escape \\{value} is past 255, the largest byte"));
                        };
                        bytes.push(b);
                    } else if c == 'x' {
                        let hex: String = self.src[self.pos..].chars().take(2).collect();
                        let Some(b) = (hex.len() == 2)
                            .then(|| u8::from_str_radix(&hex, 16).ok())
                            .flatten()
                        else {
                            return Err("\\x needs two hex digits, as in \\x41".to_string());
                        };
                        self.pos += 2;
                        bytes.push(b);
                    } else if c == 'u' {
                        let rest = &self.src[self.pos..];
                        let c = rest
                            .strip_prefix('{')
                            .and_then(|r| r.split_once('}'))
                            .and_then(|(hex, _)| u32::from_str_radix(hex, 16).ok())
                            .and_then(char::from_u32);
                        let Some(c) = c else {
                            return Err(
                                "\\u needs a code point in braces, as in \\u{e9}".to_string()
                            );
                        };
                        self.pos += rest.find('}').unwrap() + 1;
                        bytes.extend_from_slice(c.encode_utf8(&mut [0; 4]).as_bytes());
                    } else {
                        return Err(format!("unknown escape \\{c}"));
                    }
                }
                Some(c) => bytes.extend_from_slice(c.encode_utf8(&mut [0; 4]).as_bytes()),
            }
        }
        String::from_utf8(bytes)
            .map_err(|_| "a string's escapes don't spell valid UTF-8 text".to_string())
    }

    /// Reads `(- -9223372036854775807 1)`, how export spells the smallest
    /// integer, which Lua would otherwise read as a float. No other list is
    /// accepted.
    fn min_int(&mut self) -> Read<Datum> {
        const MESSAGE: &str =
            "the only list accepted is (- -9223372036854775807 1), the smallest integer";
        const UNCLOSED: &str = "a `(` is never closed";
        self.bump();
        for word in ["-", "-9223372036854775807", "1"] {
            self.skip_space();
            if self.peek().is_none() {
                return Err(UNCLOSED.to_string());
            }
            let start = self.pos;
            while self.peek().is_some_and(|c| !is_delimiter(c)) {
                self.bump();
            }
            if &self.src[start..self.pos] != word {
                return Err(MESSAGE.to_string());
            }
        }
        self.skip_space();
        match self.peek() {
            None => return Err(UNCLOSED.to_string()),
            Some(')') => {}
            Some(_) => return Err(MESSAGE.to_string()),
        }
        self.bump();
        Ok(Datum::Int(i64::MIN))
    }

    /// Reads a `:keyword`, `true`, `false`, or a decimal integer.
    fn atom(&mut self) -> Read<Datum> {
        let start = self.pos;
        while self.peek().is_some_and(|c| !is_delimiter(c)) {
            self.bump();
        }
        let text = &self.src[start..self.pos];
        if let Some(word) = text.strip_prefix(':') {
            if word.is_empty() {
                return Err("a `:` needs a word after it, as in :kind".to_string());
            }
            if !word.chars().all(is_keyword_char) {
                return Err(format!(
                    "unexpected `{text}`: a :keyword has letters, digits, and _-!?*+<>=/%. after the `:`; write other text as a string"
                ));
            }
            return Ok(Datum::Str(word.to_string()));
        }
        match text {
            "true" => return Ok(Datum::Bool(true)),
            "false" => return Ok(Datum::Bool(false)),
            _ => {}
        }
        let digits = text.strip_prefix('-').unwrap_or(text);
        if digits.is_empty() || !digits.bytes().all(|b| b.is_ascii_digit()) {
            return Err(format!(
                "unexpected `{text}`: expected a table, sequence, string, :keyword, integer, true, or false"
            ));
        }
        text.parse()
            .map(Datum::Int)
            .map_err(|_| format!("integer {text} doesn't fit in 64 bits"))
    }
}

/// Converts checked data to a [`Tree`], or says how it doesn't fit.
///
/// This recurses once per level of the tree, so the work for one node is
/// in [`kind_of`], which isn't inlined, keeping each level's stack frame
/// small enough for [`MAX_DEPTH`] on a 2 MB stack.
fn convert(datum: &Datum) -> Read<Tree> {
    let Datum::Table(fields) = datum else {
        return Err(format!("a node is {}, not a table", datum.describe()));
    };
    let kind = kind_of(fields)?;
    let children = match field(fields, "children") {
        None => Vec::new(),
        Some(Datum::Seq(items)) => items.iter().map(convert).collect::<Read<_>>()?,
        Some(other) => return Err(format!(":children is {}", other.describe())),
    };
    Ok(Tree { kind, children })
}

fn field<'a>(fields: &'a [(String, Datum)], key: &str) -> Option<&'a Datum> {
    fields.iter().find(|(k, _)| k == key).map(|(_, v)| v)
}

fn string<'a>(fields: &'a [(String, Datum)], key: &str) -> Read<&'a str> {
    match field(fields, key) {
        Some(Datum::Str(s)) => Ok(s),
        _ => Err(format!(":{key} isn't a string")),
    }
}

fn strings<'a>(fields: &'a [(String, Datum)], key: &str) -> Read<Vec<&'a str>> {
    let Some(Datum::Seq(items)) = field(fields, key) else {
        return Err(format!(":{key} isn't a sequence"));
    };
    items
        .iter()
        .map(|item| match item {
            Datum::Str(s) => Ok(s.as_str()),
            _ => Err(format!(":{key} holds {}", item.describe())),
        })
        .collect()
}

fn binding(s: &str) -> Read<Symbol> {
    Symbol::binding(s).map_err(|err| err.to_string())
}

fn bindings(fields: &[(String, Datum)], key: &str) -> Read<Vec<Symbol>> {
    strings(fields, key)?.into_iter().map(binding).collect()
}

#[inline(never)]
fn kind_of(fields: &[(String, Datum)]) -> Read<Kind> {
    let kind = string(fields, "kind")?;
    let value = field(fields, "value");
    Ok(match kind {
        "int" => match value {
            Some(Datum::Int(v)) => Kind::Int(*v),
            _ => return Err("an :int node's :value isn't an integer".to_string()),
        },
        "bool" => match value {
            Some(Datum::Bool(v)) => Kind::Bool(*v),
            _ => return Err("a :bool node's :value isn't a boolean".to_string()),
        },
        "str" => Kind::Str(string(fields, "value")?.to_string()),
        "nil" => Kind::Nil,
        "sym" => {
            Kind::Sym(Symbol::reference(string(fields, "name")?).map_err(|err| err.to_string())?)
        }
        "if" => Kind::If,
        "call" => Kind::Call,
        "list" => Kind::List,
        "length" => Kind::Length,
        "fn" => Kind::Fn {
            name: match field(fields, "name") {
                None => None,
                Some(_) => Some(binding(string(fields, "name")?)?),
            },
            params: bindings(fields, "params")?,
        },
        "let" => Kind::Let(bindings(fields, "names")?),
        "do" => Kind::Do,
        "local" => Kind::Local(binding(string(fields, "name")?)?),
        "var" => Kind::Var(binding(string(fields, "name")?)?),
        "set" => Kind::Set,
        "each" => Kind::Each(bindings(fields, "names")?),
        "for" => Kind::For(binding(string(fields, "name")?)?),
        "table" => Kind::Table(
            strings(fields, "keys")?
                .into_iter()
                .map(str::to_string)
                .collect(),
        ),
        "." => Kind::Dot,
        other => Kind::Operator(
            other
                .parse()
                .map_err(|()| format!("unknown node kind :{other}"))?,
        ),
    })
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::load::shape;

    /// Builds a tree of the kinds that hold values: the integer extremes as
    /// operands, strings that need each kind of escape, and a function,
    /// lists, a call, and a let around them. Returns its root.
    /// [`fennel_corpus`] covers every kind.
    async fn corpus(db: &Database) -> db::Result<i64> {
        let mut ops = Vec::new();
        for op in ["+", "-", "*", "/", "//", "=", "not=", "<", ">", "<=", ">="] {
            let a = db.insert_literal(i64::MIN).await?;
            let b = db.insert_literal(i64::MAX).await?;
            ops.push(db.insert_op(op, &[a, b]).await?);
        }
        let mut strings = Vec::new();
        for s in [
            "",
            "plain",
            "a\"b\\c\nd",
            "\r\t\u{1}\u{7f}7",
            "caf\u{e9} \u{1f600}",
        ] {
            strings.push(db.insert_string(s).await?);
        }
        let x = db.insert_sym("x").await?;
        let y = db.insert_sym("y").await?;
        let less = db.insert_op("<", &[x, y]).await?;
        let n = db.insert_literal(-7).await?;
        let tostring = db.insert_sym("tostring").await?;
        let text = db.insert_call(tostring, &[n]).await?;
        let cat = db.insert_op("..", &[strings[2], text]).await?;
        let q = db.insert_string("q").await?;
        let branch = db.insert_if(less, cat, q).await?;
        let f = db.insert_fn(None, &["x", "y"], &[branch]).await?;

        let t = db.insert_bool(true).await?;
        let fl = db.insert_bool(false).await?;
        let empty = db.insert_list(&[]).await?;
        let mut elements = vec![t, fl, empty];
        elements.extend(&ops);
        elements.extend(&strings);
        let all = db.insert_list(&elements).await?;
        let g = db.insert_fn(Some("g"), &[], &[all]).await?;

        let one = db.insert_literal(1).await?;
        let two = db.insert_literal(2).await?;
        let l1 = db.insert_list(&[one]).await?;
        let l2 = db.insert_list(&[l1, two]).await?;
        let i = db.insert_literal(1).await?;
        let h = db.insert_dot(l2, &[i, i]).await?;

        let fv = db.insert_sym("f").await?;
        let len = db.insert_length(l1).await?;
        let tv = db.insert_sym("tree-node").await?;
        let key = db.insert_string("kind").await?;
        let kind = db.insert_dot(tv, &[key]).await?;
        let call = db.insert_call(fv, &[len, kind]).await?;
        let gv = db.insert_sym("g").await?;
        let thunk_call = db.insert_call(gv, &[]).await?;
        let body = db.insert_list(&[call, thunk_call]).await?;
        db.insert_let(&[("f", f), ("g", g), ("h", h)], &[body])
            .await
    }

    /// The message of the syntax error that reading `src` fails with.
    fn syntax_error(src: &str) -> String {
        match read(src) {
            Err(Error::Syntax(message)) => message,
            other => panic!(
                "expected a syntax error for {src:?}, got {:?}",
                other.map(|_| ())
            ),
        }
    }

    /// Reads `src` and converts it, as [`Database::insert`] does.
    fn parse(src: &str) -> Result<Tree> {
        convert(&read(src)?.datum).map_err(Error::MalformedTree)
    }

    async fn entity_count(db: &Database) -> i64 {
        sqlx::query_scalar("SELECT count(*) FROM entities")
            .fetch_one(&db.pool)
            .await
            .unwrap()
    }

    #[tokio::test]
    async fn load_import_load_is_identical() -> Result<()> {
        let db = Database::open_in_memory().await?;
        let root = corpus(&db).await?;
        let exported = shape(&db, root).await?;
        for kind in [
            ":int", ":bool", ":str", ":sym", ":if", ":fn", ":call", ":let", ":list", ":length",
            "\".\"", "\"//\"",
        ] {
            assert!(exported.contains(&format!(":kind {kind}")), "{kind}");
        }

        let copy = Database::open_in_memory().await?;
        let imported = copy.import(&exported).await?;
        assert_eq!(shape(&copy, imported).await?, exported);

        // Importing into a store that already has nodes works the same.
        let again = db.import(&exported).await?;
        assert_ne!(again, root);
        assert_eq!(shape(&db, again).await?, exported);
        Ok(())
    }

    #[tokio::test]
    async fn import_numbers_children_first() -> Result<()> {
        let db = Database::open_in_memory().await?;
        let root = db
            .import("{:kind \"+\" :children [{:kind :int :value 1} {:kind :int :value 2}]}")
            .await?;
        assert_eq!(root, 3);
        assert_eq!(db.parents(1).await.unwrap(), [(3, 1)]);
        assert_eq!(db.parents(2).await.unwrap(), [(3, 2)]);
        Ok(())
    }

    #[test]
    fn reads_the_smallest_integer_spelling_and_no_other_list() {
        let min = |src: &str| parse(&format!("{{:kind :int :value {src}}}"));
        for src in [
            "(- -9223372036854775807 1)",
            "( -  -9223372036854775807\n1 )",
        ] {
            assert!(matches!(
                min(src),
                Ok(Tree {
                    kind: Kind::Int(i64::MIN),
                    ..
                })
            ));
        }
        for src in [
            "(- -9223372036854775807 2)",
            "(- 1 1)",
            "(- -9223372036854775807 1 1)",
            "(- -9223372036854775807",
        ] {
            assert!(min(src).is_err(), "{src}");
        }
    }

    #[test]
    fn reads_any_layout_comments_and_key_order() {
        let tidy =
            parse(r#"{:kind :fn :params ["n"] :children [{:kind :sym :name "n"}]}"#).unwrap();
        let loose = parse(
            ";; identity\n\
             {\"children\" [ { :name :n  :kind \"sym\" } ] ; the body\n\
              :params [ :n ]\n\
              :kind :fn}\n\n",
        )
        .unwrap();
        assert_eq!(tidy, loose);
    }

    #[test]
    fn decodes_lua_string_escapes() {
        let value = |src: &str| match parse(&format!("{{:kind :str :value {src}}}")) {
            Ok(Tree {
                kind: Kind::Str(s), ..
            }) => s,
            other => panic!("{src}: {other:?}"),
        };
        assert_eq!(
            value(r#""\a\b\f\n\r\t\v\\\"\'""#),
            "\x07\x08\x0c\n\r\t\x0b\\\"'"
        );
        assert_eq!(value(r#""\0097\65\x41\u{e9}""#), "\t7AA\u{e9}");
        assert_eq!(value("\"line\\\nnext\""), "line\nnext");
        assert_eq!(value("\"raw\nnewline \u{e9}\""), "raw\nnewline \u{e9}");
        assert_eq!(value(r#""\195\169""#), "\u{e9}");
    }

    #[test]
    fn reports_what_is_wrong_with_the_text() {
        let cases: &[(&str, &str)] = &[
            ("", "unexpected end of file"),
            ("{:kind :int :value 1", "a `{` is never closed"),
            ("{:kind :list :children [", "a `[` is never closed"),
            ("{:kind :str :value \"ab", "a string is never closed"),
            ("{:kind :int :value 1} x", "unexpected text after the tree"),
            ("{:kind :int :value 1}}", "unexpected text after the tree"),
            (
                "{:kind :int :value}",
                "the key :value has no value after it",
            ),
            ("{:kind :int 1 2}", "table keys must be strings"),
            (
                "(+ 1 2)",
                "the only list accepted is (- -9223372036854775807 1)",
            ),
            ("(", "a `(` is never closed"),
            (
                "{:kind :int :value (- -9223372036854775807 1",
                "a `(` is never closed",
            ),
            (
                "{:kind :int :value (- -9223372036854775807 2)}",
                "the only list accepted",
            ),
            ("{:kind :int :value )}", "unexpected `)`"),
            ("{:kind :int :value 1.5}", "unexpected `1.5`"),
            ("{:kind :int :value nil}", "unexpected `nil`"),
            ("{:kind : :value 1}", "needs a word after it"),
            ("{:kind :a,b}", "unexpected `:a,b`: a :keyword has letters"),
            ("{:kind :a'b}", "unexpected `:a'b`"),
            (
                "{:kind :int :value 99999999999999999999}",
                "doesn't fit in 64 bits",
            ),
            ("{:kind :str :value \"\\q\"}", "unknown escape \\q"),
            ("{:kind :str :value \"\\256\"}", "past 255"),
            ("{:kind :str :value \"\\xg0\"}", "two hex digits"),
            ("{:kind :str :value \"\\u{zz}\"}", "code point in braces"),
            ("{:kind :str :value \"\\255\"}", "valid UTF-8"),
            ("{:kind :int :kind :int :value 1}", "duplicate key :kind"),
            ("{\"kind\" :int :kind :int :value 1}", "duplicate key :kind"),
        ];
        for (src, needle) in cases {
            let message = syntax_error(src);
            assert!(message.contains(needle), "{src:?}: {message:?}");
        }
    }

    #[test]
    fn keywords_read_as_fennel_reads_them() {
        let value = |src: &str| match parse(&format!("{{:kind :str :value {src}}}")) {
            Ok(Tree {
                kind: Kind::Str(s), ..
            }) => s,
            other => panic!("{src}: {other:?}"),
        };
        for word in ["a.b", "a/b", "+", "<=", "x?", "a-b", "%", "not="] {
            assert_eq!(value(&format!(":{word}")), word);
        }
    }

    #[tokio::test]
    async fn insert_refuses_a_tree_that_does_not_fit_the_format() -> Result<()> {
        let db = Database::open_in_memory().await?;
        for (src, needle) in [
            ("[1 2]", "a node is a sequence, not a table"),
            ("{:kind :nope}", "unknown node kind :nope"),
            (
                "{:kind :int :value true}",
                ":int node's :value isn't an integer",
            ),
            ("{:kind :sym :name \"2x\"}", "invalid symbol"),
            (
                "{:kind :call :children []}",
                "a :call node has the wrong number of children",
            ),
            (
                "{:kind :int :value 1 :children [{:kind :nil}]}",
                "a :int node has the wrong number of children",
            ),
        ] {
            match db.import(src).await {
                Err(Error::MalformedTree(message)) => {
                    assert!(message.contains(needle), "{src}: {message}")
                }
                other => panic!("{src}: {:?}", other.map(|_| ())),
            }
        }
        Ok(())
    }

    /// `levels` nested one-element lists around an int.
    fn nested_lists(levels: usize) -> String {
        let open = "{:kind :list :children [".repeat(levels);
        format!("{open}{{:kind :int :value 1}}{}", "]}".repeat(levels))
    }

    #[tokio::test]
    async fn imports_and_loads_trees_at_the_depth_limit() -> Result<()> {
        let db = Database::open_in_memory().await?;
        let root = db.import(&nested_lists(MAX_DEPTH / 2)).await?;
        assert!(shape(&db, root).await?.ends_with(&format!(
            "{{:kind :int :value 1}}{}",
            "]}".repeat(MAX_DEPTH / 2)
        )));
        Ok(())
    }

    #[test]
    fn rejects_nesting_past_the_limit() {
        let message = syntax_error(&nested_lists(MAX_DEPTH / 2 + 1));
        assert!(message.contains("nest more than 127 deep"), "{message}");
        let message = syntax_error(&"[".repeat(100_000));
        assert!(message.contains("nest more than 127 deep"), "{message}");
    }

    #[tokio::test]
    async fn a_bad_field_inserts_nothing() -> Result<()> {
        let db = Database::open_in_memory().await?;
        let bad = "{:kind :list :children [{:kind :int :value 1} {:kind :sym :name \"2x\"}]}";
        assert!(matches!(db.import(bad).await, Err(Error::MalformedTree(_))));
        assert_eq!(entity_count(&db).await, 0);
        Ok(())
    }

    /// Builds a tree that holds every Fennel-form kind and every Fennel
    /// operator, with the shared `if` in its two-child and multi-branch
    /// forms, and returns its root:
    ///
    /// ```fennel
    /// (let [t {"" nil :kind "a\"b\n" "k=v" [1]}
    ///       count-up (fn count-up [n] (local acc 0) (do (+ n 1)))]
    ///   (var total 0)
    ///   (each [i v (ipairs xs)] (set total (+ total v)))
    ///   (for [j 10 1 -1] (set (. t :kind) j) (set t.k j))
    ///   (if (= x 1) :one (not= x 2) :two :other)
    ///   (if (and a b) (or a b))
    ///   (table.insert xs (. t :kind 1))
    ///   [(- 1) (* 2 3) (/ 1 2) (// 7 2) (% 7 2) (.. "a" "b") (< 1 2) (> 1 2)
    ///    (<= 1 2) (>= 1 2) (not true) (length xs) ((fn [] nil))])
    /// ```
    async fn fennel_corpus(db: &Database) -> db::Result<i64> {
        let one = db.insert_literal(1).await?;
        let seq = db.insert_list(&[one]).await?;
        let nil = db.insert_nil().await?;
        let quoted = db.insert_string("a\"b\n").await?;
        let t = db
            .insert_table(&[("", nil), ("kind", quoted), ("k=v", seq)])
            .await?;

        let n = db.insert_sym("n").await?;
        let zero = db.insert_literal(0).await?;
        let acc = db.insert_local("acc", zero).await?;
        let n_plus_1 = db.insert_op("+", &[n, one]).await?;
        let block = db.insert_do(&[n_plus_1]).await?;
        let count_up = db
            .insert_fn(Some("count-up"), &["n"], &[acc, block])
            .await?;

        let total_var = db.insert_var("total", zero).await?;
        let ipairs = db.insert_sym("ipairs").await?;
        let xs = db.insert_sym("xs").await?;
        let iterate = db.insert_call(ipairs, &[xs]).await?;
        let total = db.insert_sym("total").await?;
        let v = db.insert_sym("v").await?;
        let sum = db.insert_op("+", &[total, v]).await?;
        let add = db.insert_set(total, sum).await?;
        let each = db.insert_each(&["i", "v"], iterate, &[add]).await?;

        let ten = db.insert_literal(10).await?;
        let minus_one = db.insert_literal(-1).await?;
        let t_ref = db.insert_sym("t").await?;
        let kind = db.insert_string("kind").await?;
        let slot = db.insert_dot(t_ref, &[kind]).await?;
        let j = db.insert_sym("j").await?;
        let set_slot = db.insert_set(slot, j).await?;
        let field = db.insert_sym("t.k").await?;
        let set_field = db.insert_set(field, j).await?;
        let for_loop = db
            .insert_for("j", ten, one, minus_one, &[set_slot, set_field])
            .await?;

        let x = db.insert_sym("x").await?;
        let two = db.insert_literal(2).await?;
        let is_one = db.insert_op("=", &[x, one]).await?;
        let not_two = db.insert_op("not=", &[x, two]).await?;
        let s_one = db.insert_string("one").await?;
        let s_two = db.insert_string("two").await?;
        let s_other = db.insert_string("other").await?;
        let branches = db
            .insert_if_branches(&[is_one, s_one, not_two, s_two, s_other])
            .await?;
        let a = db.insert_sym("a").await?;
        let b = db.insert_sym("b").await?;
        let both = db.insert_op("and", &[a, b]).await?;
        let either = db.insert_op("or", &[a, b]).await?;
        let when = db.insert_if_branches(&[both, either]).await?;

        let insert = db.insert_sym("table.insert").await?;
        let deep = db.insert_dot(t_ref, &[kind, one]).await?;
        let call = db.insert_call(insert, &[xs, deep]).await?;

        let mut ops = Vec::new();
        for (op, operands) in [
            ("-", vec![one]),
            ("*", vec![two, ten]),
            ("/", vec![one, two]),
            ("//", vec![ten, two]),
            ("%", vec![ten, two]),
            ("..", vec![s_one, s_two]),
            ("<", vec![one, two]),
            (">", vec![one, two]),
            ("<=", vec![one, two]),
            (">=", vec![one, two]),
            ("length", vec![xs]),
        ] {
            ops.push(db.insert_op(op, &operands).await?);
        }
        let truth = db.insert_bool(true).await?;
        ops.push(db.insert_op("not", &[truth]).await?);
        let thunk = db.insert_fn(None, &[], &[nil]).await?;
        ops.push(db.insert_call(thunk, &[]).await?);
        let results = db.insert_list(&ops).await?;

        db.insert_let(
            &[("t", t), ("count-up", count_up)],
            &[total_var, each, for_loop, branches, when, call, results],
        )
        .await
    }

    #[tokio::test]
    async fn fennel_forms_load_import_load_is_identical() -> Result<()> {
        let db = Database::open_in_memory().await?;
        let root = fennel_corpus(&db).await?;
        let exported = shape(&db, root).await?;
        for kind in [
            ":nil", ":sym", ":fn", ":let", ":do", ":local", ":var", ":set", ":each", ":for",
            ":table", ":if", ":call", ":list", ":length", "\".\"",
        ] {
            assert!(exported.contains(&format!(":kind {kind}")), "{kind}");
        }
        for op in crate::operator::ALL {
            assert!(
                exported.contains(&format!(":kind {}", crate::load::kind_key(op.as_str()))),
                "{op}"
            );
        }

        let copy = Database::open_in_memory().await?;
        let imported = copy.import(&exported).await?;
        assert_eq!(shape(&copy, imported).await?, exported);

        // Fennel reads the tree as the table it describes.
        let output = std::process::Command::new("fennel")
            .args([
                "-e",
                &format!(
                    "(let [t {exported}] (print t.kind (. t.children 1 :keys 3) (. t.children 2 :name)))"
                ),
            ])
            .output()
            .expect("fennel on PATH");
        assert!(
            output.status.success(),
            "{}",
            String::from_utf8_lossy(&output.stderr)
        );
        assert_eq!(
            String::from_utf8_lossy(&output.stdout).trim(),
            "let\tk=v\tcount-up"
        );
        Ok(())
    }
}
