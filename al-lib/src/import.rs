//! Read an `al export` literal back into the store.
//!
//! [`parse`] reads the text in two passes. The reader turns it into generic
//! data (tables, sequences, strings, integers, booleans), and the converter
//! checks that data against the export format (see [`Database::export`]):
//! every node kind, its fields, its child count, and its names. Only a tree
//! that passes both is inserted, so a mistake in a large file leaves the
//! store unchanged and the error names the line and column. Al's old node
//! kinds (`op`, `strop`, `index`, `concat`, and `field`) are refused with
//! the Fennel form to write instead; see [`removed_kind`].
//!
//! A file holds one tree after a [`HEADER`] line, which `al export` writes
//! first and [`Database::import`] requires. Al's exports from before the
//! Fennel subset have no header, and they used `fn`, `let`, and `var` with
//! other meanings (a `let` whose names all saw each other, a `var` that
//! was a reference), so the header is what keeps such a file from loading
//! with a changed meaning. [`Database::import_tree`] and [`parse`] read a
//! tree without the header.
//!
//! The reader accepts the subset of Fennel that the format needs, in any
//! layout: `{}` tables with string keys (`:kind` or `"kind"`), `[]`
//! sequences, double-quoted strings with Lua's escapes, `:keyword` strings,
//! decimal integers (and `(- -9223372036854775807 1)` for the smallest),
//! `true`, `false`, and `;` comments. Fennel itself would
//! read the same text to the same value.

use crate::db::{self, Database};
use crate::operator::Operator;
use crate::symbol::Symbol;

/// Deeper nesting of tables and sequences is rejected instead of overflowing
/// the stack, which is 2 MB on a test thread. A node's children sit two levels
/// below it, inside `:children`, so this allows trees 256 nodes deep; the
/// compiler is about 30.
const MAX_DEPTH: usize = 512;

#[derive(Debug, thiserror::Error)]
pub enum Error {
    #[error("line {line}, column {column}: {message}")]
    Syntax {
        line: usize,
        column: usize,
        message: String,
    },
    #[error(
        "this file doesn't start with the line `{HEADER}`, so it isn't an `al export` file, and `al import` reads only those, not Fennel source. If it's an export from before the Fennel subset, this al can't load it, because its fn, let, and var nodes meant something else then (a let's names all saw each other, and a var was a reference). To port it, rewrite it in the Fennel-form kinds (`al help` lists their insert commands) and start it with that line. A tree written by hand needs the line too."
    )]
    MissingHeader,
    #[error("this file is in al export format {0}, but this al reads only `{HEADER}`")]
    OtherFormat(String),
    #[error(transparent)]
    Db(#[from] db::Error),
}

pub type Result<T> = std::result::Result<T, Error>;

/// The first line of an export file, which [`Database::export`] writes
/// and [`Database::import`] requires. Fennel reads it as a comment.
///
/// Al's exports from before the Fennel subset had no header, so its absence
/// is how import refuses one, whose `fn`, `let`, and `var` nodes it would
/// otherwise read with their new meaning. The number is for a later format
/// change to bump; format 1 is the headerless one.
pub const HEADER: &str = ";; al export format 2";

/// Checks that `src` starts with [`HEADER`] on a line of its own.
pub fn check_header(src: &str) -> Result<()> {
    let first = src.split('\n').next().unwrap_or("");
    if first == HEADER {
        return Ok(());
    }
    match first.strip_prefix(";; al export format ") {
        Some(version) => Err(Error::OtherFormat(version.to_string())),
        None => Err(Error::MissingHeader),
    }
}

/// One node read from an export, checked, with its children.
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
    /// Inserts the tree in `src`, an export file as `al export` prints it,
    /// starting with [`HEADER`], and returns the root's entity ID. Nodes
    /// are inserted children first, left to right, as the `al insert-*`
    /// commands would build them, so exporting the root gives back `src`
    /// exactly when `src` came from `al export`.
    pub async fn import(&self, src: &str) -> Result<i64> {
        check_header(src)?;
        self.import_tree(src).await
    }

    /// [`Database::import`] without the header check, for a tree that
    /// isn't read from a file, such as [`Database::export_tree`]'s.
    pub async fn import_tree(&self, src: &str) -> Result<i64> {
        let tree = parse(src)?;
        self.insert_tree(&tree).await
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

    async fn insert_node(&self, kind: &Kind, ids: &[i64]) -> db::Result<i64> {
        match kind {
            Kind::Int(v) => self.insert_literal(*v).await,
            Kind::Bool(v) => self.insert_bool(*v).await,
            Kind::Str(v) => self.insert_string(v).await,
            Kind::If => self.insert_if_branches(ids).await,
            Kind::Call => self.insert_call(ids[0], &ids[1..]).await,
            Kind::List => self.insert_list(ids).await,
            Kind::Length => self.insert_length(ids[0]).await,
            Kind::Nil => self.insert_nil().await,
            Kind::Sym(name) => self.insert_sym(name.as_str()).await,
            Kind::Fn { name, params } => {
                let params: Vec<&str> = params.iter().map(Symbol::as_str).collect();
                self.insert_fn(name.as_ref().map(Symbol::as_str), &params, ids)
                    .await
            }
            Kind::Let(names) => {
                let bindings: Vec<(&str, i64)> = names
                    .iter()
                    .map(Symbol::as_str)
                    .zip(ids.iter().copied())
                    .collect();
                self.insert_let(&bindings, &ids[names.len()..]).await
            }
            Kind::Do => self.insert_do(ids).await,
            Kind::Local(name) => self.insert_local(name.as_str(), ids[0]).await,
            Kind::Var(name) => self.insert_var(name.as_str(), ids[0]).await,
            Kind::Set => self.insert_set(ids[0], ids[1]).await,
            Kind::Each(names) => {
                let names: Vec<&str> = names.iter().map(Symbol::as_str).collect();
                self.insert_each(&names, ids[0], &ids[1..]).await
            }
            Kind::For(name) => {
                self.insert_for(name.as_str(), ids[0], ids[1], ids[2], &ids[3..])
                    .await
            }
            Kind::Table(keys) => {
                let entries: Vec<(&str, i64)> = keys
                    .iter()
                    .map(String::as_str)
                    .zip(ids.iter().copied())
                    .collect();
                self.insert_table(&entries).await
            }
            Kind::Dot => self.insert_dot(ids[0], &ids[1..]).await,
            Kind::Operator(op) => self.insert_op(op.as_str(), ids).await,
        }
    }
}

/// Reads and checks the tree in `src` without touching a store.
pub fn parse(src: &str) -> Result<Tree> {
    let mut reader = Reader { src, pos: 0 };
    let result = reader.datum(0).and_then(|datum| {
        reader.skip_space();
        if reader.pos < src.len() {
            return Located::error(
                reader.pos,
                "unexpected text after the tree: a file holds one tree",
            );
        }
        node(&datum, 0)
    });
    result.map_err(|err| {
        let before = &src[..err.at];
        let line = before.matches('\n').count() + 1;
        let column = before.rsplit('\n').next().unwrap_or("").chars().count() + 1;
        Error::Syntax {
            line,
            column,
            message: err.message,
        }
    })
}

/// A syntax error at a byte offset; [`parse`] turns it into a line and column.
struct SyntaxError {
    at: usize,
    message: String,
}

type Parsed<T> = std::result::Result<T, SyntaxError>;

/// Generic data as the reader sees it, before it means a node.
enum Datum {
    Int(i64),
    Bool(bool),
    Str(String),
    Seq(Vec<Located>),
    Table(Vec<(Located, Located)>),
}

struct Located {
    /// Byte offset of the datum's first character.
    at: usize,
    datum: Datum,
}

impl Located {
    fn error<T>(at: usize, message: impl Into<String>) -> Parsed<T> {
        Err(SyntaxError {
            at,
            message: message.into(),
        })
    }

    fn describe(&self) -> &'static str {
        match self.datum {
            Datum::Int(_) => "an integer",
            Datum::Bool(_) => "a boolean",
            Datum::Str(_) => "a string",
            Datum::Seq(_) => "a sequence",
            Datum::Table(_) => "a table",
        }
    }
}

struct Reader<'a> {
    src: &'a str,
    pos: usize,
}

fn is_delimiter(c: char) -> bool {
    c.is_whitespace() || "()[]{}\";".contains(c)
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

    fn datum(&mut self, depth: usize) -> Parsed<Located> {
        self.skip_space();
        let at = self.pos;
        if depth > MAX_DEPTH && matches!(self.peek(), Some('{' | '[')) {
            return Located::error(
                at,
                format!("tables and sequences nest more than {MAX_DEPTH} deep"),
            );
        }
        let datum = match self.peek() {
            None => return Located::error(at, "unexpected end of file: expected a value"),
            Some('{') => {
                self.bump();
                let mut entries = Vec::new();
                while let Some(key) = self.item(at, '{', '}', depth)? {
                    let Datum::Str(_) = key.datum else {
                        return Located::error(
                            key.at,
                            format!(
                                "table keys must be strings such as :kind, not {}",
                                key.describe()
                            ),
                        );
                    };
                    let Some(value) = self.item(at, '{', '}', depth)? else {
                        return Located::error(key.at, "this key has no value after it");
                    };
                    entries.push((key, value));
                }
                Datum::Table(entries)
            }
            Some('[') => {
                self.bump();
                let mut items = Vec::new();
                while let Some(item) = self.item(at, '[', ']', depth)? {
                    items.push(item);
                }
                Datum::Seq(items)
            }
            Some('"') => Datum::Str(self.string()?),
            Some('(') => self.min_int()?,
            Some(c @ (']' | '}' | ')')) => {
                return Located::error(at, format!("unexpected `{c}`"));
            }
            Some(_) => self.atom()?,
        };
        Ok(Located { at, datum })
    }

    /// Reads the next element of a table or sequence, or `None` at `close`.
    fn item(
        &mut self,
        open_at: usize,
        open: char,
        close: char,
        depth: usize,
    ) -> Parsed<Option<Located>> {
        self.skip_space();
        match self.peek() {
            None => Located::error(open_at, format!("this `{open}` is never closed")),
            Some(c) if c == close => {
                self.bump();
                Ok(None)
            }
            Some(_) => self.datum(depth + 1).map(Some),
        }
    }

    /// Reads a double-quoted string, decoding the escapes Lua accepts.
    fn string(&mut self) -> Parsed<String> {
        let start = self.pos;
        self.bump();
        let mut bytes = Vec::new();
        loop {
            let at = self.pos;
            match self.bump() {
                None => return Located::error(start, "this string is never closed"),
                Some('"') => break,
                Some('\\') => {
                    let Some(c) = self.bump() else {
                        return Located::error(start, "this string is never closed");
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
                            return Located::error(
                                at,
                                format!("escape \\{value} is past 255, the largest byte"),
                            );
                        };
                        bytes.push(b);
                    } else if c == 'x' {
                        let hex: String = self.src[self.pos..].chars().take(2).collect();
                        let Some(b) = (hex.len() == 2)
                            .then(|| u8::from_str_radix(&hex, 16).ok())
                            .flatten()
                        else {
                            return Located::error(at, "\\x needs two hex digits, as in \\x41");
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
                            return Located::error(
                                at,
                                "\\u needs a code point in braces, as in \\u{e9}",
                            );
                        };
                        self.pos += rest.find('}').unwrap() + 1;
                        bytes.extend_from_slice(c.encode_utf8(&mut [0; 4]).as_bytes());
                    } else {
                        return Located::error(at, format!("unknown escape \\{c}"));
                    }
                }
                Some(c) => bytes.extend_from_slice(c.encode_utf8(&mut [0; 4]).as_bytes()),
            }
        }
        String::from_utf8(bytes).or_else(|_| {
            Located::error(start, "this string's escapes don't spell valid UTF-8 text")
        })
    }

    /// Reads `(- -9223372036854775807 1)`, how export spells the smallest
    /// integer, which Lua would otherwise read as a float. No other list is
    /// accepted. Running out of input inside it reports the `(` as never
    /// closed, as for `{` and `[`.
    fn min_int(&mut self) -> Parsed<Datum> {
        const MESSAGE: &str =
            "the only list accepted is (- -9223372036854775807 1), the smallest integer";
        const UNCLOSED: &str = "this `(` is never closed";
        let at = self.pos;
        self.bump();
        for word in ["-", "-9223372036854775807", "1"] {
            self.skip_space();
            if self.peek().is_none() {
                return Located::error(at, UNCLOSED);
            }
            let start = self.pos;
            while self.peek().is_some_and(|c| !is_delimiter(c)) {
                self.bump();
            }
            if &self.src[start..self.pos] != word {
                return Located::error(at, MESSAGE);
            }
        }
        self.skip_space();
        match self.peek() {
            None => return Located::error(at, UNCLOSED),
            Some(')') => {}
            Some(_) => return Located::error(at, MESSAGE),
        }
        self.bump();
        Ok(Datum::Int(i64::MIN))
    }

    /// Reads a `:keyword`, `true`, `false`, or a decimal integer.
    fn atom(&mut self) -> Parsed<Datum> {
        let at = self.pos;
        while self.peek().is_some_and(|c| !is_delimiter(c)) {
            self.bump();
        }
        let text = &self.src[at..self.pos];
        if let Some(word) = text.strip_prefix(':') {
            if word.is_empty() {
                return Located::error(at, "a `:` needs a word after it, as in :kind");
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
            return Located::error(
                at,
                format!(
                    "unexpected `{text}`: expected a table, sequence, string, :keyword, integer, true, or false"
                ),
            );
        }
        text.parse()
            .map(Datum::Int)
            .or_else(|_| Located::error(at, format!("integer {text} doesn't fit in 64 bits")))
    }
}

const KINDS: &str = "int, bool, str, nil, sym, if, call, list, length, fn, let, do, local, var, set, each, for, table, \".\", or a Fennel operator such as \"+\"";

/// Why `kind` is refused, with the Fennel form to write instead, when it
/// is one of Al's old node kinds (or `==` or `!=`, Al's spellings of two
/// operators); `None` for any other kind. `op` is the node's `:op` field,
/// when it has one, so the message can name the one operator to use.
///
/// The old kinds had Al's semantics (an `al-` prefix on every name, a
/// flooring `/`), so a tree that used them can't be read as Fennel forms
/// without a decision only its author can make. The message says what to
/// write, and the tree stays out of the store. Three old kinds, `fn`,
/// `let`, and `var`, share their names with Fennel forms, so they aren't
/// here: a file from before the Fennel subset is refused by its missing
/// [`HEADER`] instead, and an old `var` reference by its missing value.
pub fn removed_kind(kind: &str, op: Option<&str>) -> Option<String> {
    const FORMS: &str = "{:kind \"+\" :children [...]}";
    let operator = |op: &str| -> Option<String> {
        let (fennel, why) = match op {
            "==" => ("=", ", since Fennel spells == as ="),
            "!=" => ("not=", ", since Fennel spells != as not="),
            "/" => (
                "//",
                ", since Al's / floored and Fennel's / divides to a float",
            ),
            "+" | "-" | "*" | "<" | ">" | "<=" | ">=" => (op, ""),
            _ => return None,
        };
        Some(format!(
            "use the operator as the kind, here {{:kind \"{fennel}\" :children [...]}}{why}"
        ))
    };
    let instead = match kind {
        "==" | "!=" => {
            let fennel = if kind == "==" { "=" } else { "not=" };
            return Some(format!(
                "unknown node kind :{kind}: Fennel spells it {fennel}, as in {{:kind \"{fennel}\" :children [...]}}"
            ));
        }
        "op" => op.and_then(operator).unwrap_or_else(|| {
            format!(
                "use the operator as the kind, as in {FORMS}, with = and not= for == and !=, and // for Al's flooring /"
            )
        }),
        "strop" => match op {
            Some("..") => "use the operator as the kind, here {:kind \"..\" :children [...]}".to_string(),
            Some("int->string") => "Fennel has no int->string, so call tostring: {:kind :call :children [{:kind :sym :name \"tostring\"} ...]}".to_string(),
            Some("string->fennel") => "Fennel has no string->fennel, so define a function that quotes with string.gsub, as the compiler's own string->fennel does".to_string(),
            _ => "use {:kind \"..\" ...} for .., a call to tostring for int->string, and a function using string.gsub (as the compiler's string->fennel) for string->fennel".to_string(),
        },
        "index" => "use \".\": {:kind \".\" :children [list index]}".to_string(),
        "field" => "use \".\" with a :str key: {:kind \".\" :children [table {:kind :str :value \"name\"}]}".to_string(),
        "concat" => "Fennel has no ++, so build a new list with each and table.insert, as in (let [out []] (each [_ x (ipairs a)] (table.insert out x)) (each [_ x (ipairs b)] (table.insert out x)) out)".to_string(),
        _ => return None,
    };
    Some(format!("Al's `{kind}` node kind is gone: {instead}"))
}

/// The fields of one node table, consumed as the converter reads them.
struct Fields<'a> {
    kind: String,
    at: usize,
    entries: Vec<(&'a str, &'a Located, &'a Located)>,
}

/// Parses one name of a sequence, or explains why it isn't one.
type ParseName<T> = fn(&str) -> std::result::Result<T, String>;

fn binding(s: &str) -> std::result::Result<Symbol, String> {
    Symbol::binding(s).map_err(|err| err.to_string())
}

fn any_key(s: &str) -> std::result::Result<String, String> {
    Ok(s.to_string())
}

impl<'a> Fields<'a> {
    fn take(&mut self, key: &str) -> Option<&'a Located> {
        let i = self.entries.iter().position(|(k, _, _)| *k == key)?;
        Some(self.entries.remove(i).2)
    }

    fn required(&mut self, key: &str) -> Parsed<&'a Located> {
        match self.take(key) {
            Some(value) => Ok(value),
            None => Located::error(
                self.at,
                format!("this :{} node needs a :{key} field", self.kind),
            ),
        }
    }

    fn string_of(&self, key: &str, value: &'a Located) -> Parsed<(usize, &'a str)> {
        match &value.datum {
            Datum::Str(s) => Ok((value.at, s)),
            _ => Located::error(
                value.at,
                format!(":{key} must be a string, not {}", value.describe()),
            ),
        }
    }

    fn string(&mut self, key: &str) -> Parsed<(usize, &'a str)> {
        let value = self.required(key)?;
        self.string_of(key, value)
    }

    fn parsed<T>(&mut self, key: &str, parse: ParseName<T>) -> Parsed<T> {
        let (at, s) = self.string(key)?;
        parse(s).or_else(|message| Located::error(at, message))
    }

    /// An optional field such as a `fn`'s `:name`.
    fn optional<T>(&mut self, key: &str, parse: ParseName<T>) -> Parsed<Option<T>> {
        let Some(value) = self.take(key) else {
            return Ok(None);
        };
        let (at, s) = self.string_of(key, value)?;
        parse(s)
            .map(Some)
            .or_else(|message| Located::error(at, message))
    }

    /// A sequence of distinct strings, each checked by `parse`, such as a
    /// function's `:params`.
    fn sequence<T: PartialEq>(&mut self, key: &str, parse: ParseName<T>) -> Parsed<Vec<T>> {
        let value = self.required(key)?;
        let Datum::Seq(items) = &value.datum else {
            return Located::error(
                value.at,
                format!(
                    ":{key} must be a sequence of {} such as [\"n\"], not {}",
                    if key == "keys" { "strings" } else { "names" },
                    value.describe()
                ),
            );
        };
        let mut out: Vec<T> = Vec::with_capacity(items.len());
        for item in items {
            let Datum::Str(s) = &item.datum else {
                return Located::error(
                    item.at,
                    format!("a name must be a string, not {}", item.describe()),
                );
            };
            let parsed = parse(s).or_else(|message| Located::error(item.at, message))?;
            if out.contains(&parsed) {
                return Located::error(
                    item.at,
                    if key == "keys" {
                        format!(
                            "duplicate key {}: the keys in :keys must differ",
                            crate::strings::fennel_string(s)
                        )
                    } else {
                        format!("duplicate name {s}: the names in :{key} must differ")
                    },
                );
            }
            out.push(parsed);
        }
        Ok(out)
    }

    fn children(&mut self, depth: usize) -> Parsed<Vec<Tree>> {
        let value = self.required("children")?;
        let Datum::Seq(items) = &value.datum else {
            return Located::error(
                value.at,
                format!(":children must be a sequence, not {}", value.describe()),
            );
        };
        items.iter().map(|item| node(item, depth + 1)).collect()
    }

    /// Fails on any field the kind doesn't have.
    fn finish(self) -> Parsed<()> {
        match self.entries.first() {
            None => Ok(()),
            Some((key, key_at, _)) => Located::error(
                key_at.at,
                format!("a :{} node has no :{key} field", self.kind),
            ),
        }
    }
}

/// Checks one node table and converts it and its children.
///
/// This recurses once per level of the tree, so the work for one node is
/// in functions that aren't inlined, keeping each level's stack frame
/// small enough for [`MAX_DEPTH`] on a 2 MB stack.
fn node(located: &Located, depth: usize) -> Parsed<Tree> {
    let (mut fields, kind, has_children) = kind_of(located)?;
    let mut children = Vec::new();
    if has_children {
        // Where the first child starts, for an error about a set's target.
        let first_at = fields
            .entries
            .iter()
            .find(|(key, _, _)| *key == "children")
            .and_then(|(_, _, value)| match &value.datum {
                Datum::Seq(items) => items.first().map(|item| item.at),
                _ => None,
            })
            .unwrap_or(located.at);
        children = fields.children(depth)?;
        check_node(&kind, &children, &fields, first_at)?;
    }
    fields.finish()?;
    Ok(Tree { kind, children })
}

/// Reads a node table's kind and fields other than `:children`, and says
/// whether the kind has children.
#[inline(never)]
fn kind_of(located: &Located) -> Parsed<(Fields<'_>, Kind, bool)> {
    let Datum::Table(entries) = &located.datum else {
        return Located::error(
            located.at,
            format!(
                "expected a node table such as {{:kind :int :value 1}}, not {}",
                located.describe()
            ),
        );
    };
    let mut fields = Fields {
        kind: String::new(),
        at: located.at,
        entries: Vec::with_capacity(entries.len()),
    };
    for (key, value) in entries {
        let Datum::Str(k) = &key.datum else {
            unreachable!("the reader only accepts string keys")
        };
        if fields.entries.iter().any(|(seen, _, _)| seen == k) {
            return Located::error(key.at, format!("duplicate key :{k}"));
        }
        fields.entries.push((k, key, value));
    }
    let Some(kind_value) = fields.take("kind") else {
        return Located::error(located.at, "this table has no :kind, so it isn't a node");
    };
    let Datum::Str(kind) = &kind_value.datum else {
        return Located::error(
            kind_value.at,
            format!(
                ":kind must be a string such as :int, not {}",
                kind_value.describe()
            ),
        );
    };
    let (kind_at, kind) = (kind_value.at, kind.as_str());
    fields.kind = kind.to_string();

    let leaf = |kind: Kind| (kind, false);
    let (kind, has_children) = match kind {
        "int" | "bool" | "str" => {
            let value = fields.required("value")?;
            let kind = match (kind, &value.datum) {
                ("int", Datum::Int(v)) => Kind::Int(*v),
                ("bool", Datum::Bool(v)) => Kind::Bool(*v),
                ("str", Datum::Str(v)) => Kind::Str(v.clone()),
                _ => {
                    let expected = match kind {
                        "int" => "an integer",
                        "bool" => "true or false",
                        _ => "a string",
                    };
                    return Located::error(
                        value.at,
                        format!(
                            "the :value of a :{kind} node must be {expected}, not {}",
                            value.describe()
                        ),
                    );
                }
            };
            leaf(kind)
        }
        "nil" => leaf(Kind::Nil),
        "sym" => leaf(Kind::Sym(fields.parsed("name", |s| {
            Symbol::reference(s).map_err(|e| e.to_string())
        })?)),
        _ => {
            let kind = match kind {
                "if" => Kind::If,
                "call" => Kind::Call,
                "let" => {
                    let names = fields.sequence("names", binding)?;
                    if names.is_empty() {
                        return Located::error(
                            located.at,
                            "a :let node needs at least one name in :names",
                        );
                    }
                    Kind::Let(names)
                }
                "list" => Kind::List,
                "length" => Kind::Length,
                "fn" => Kind::Fn {
                    name: fields.optional("name", binding)?,
                    params: fields.sequence("params", binding)?,
                },
                "do" => Kind::Do,
                "local" => Kind::Local(fields.parsed("name", binding)?),
                // Al's old var was a reference, a :name with no children.
                // A file that says it is in this format can still hold one
                // when it was ported by hand, so say what it is now.
                "var" if !fields.entries.iter().any(|(key, _, _)| *key == "children") => {
                    return Located::error(
                        kind_at,
                        "a :var declares a variable, with a :name and its value as the one child; Al's old var, a reference with no value, is now a sym: {:kind :sym :name \"x\"}",
                    );
                }
                "var" => Kind::Var(fields.parsed("name", binding)?),
                "set" => Kind::Set,
                "each" => {
                    let names = fields.sequence("names", binding)?;
                    if names.is_empty() {
                        return Located::error(
                            located.at,
                            "an :each node needs at least one name in :names",
                        );
                    }
                    Kind::Each(names)
                }
                "for" => Kind::For(fields.parsed("name", binding)?),
                "table" => Kind::Table(fields.sequence("keys", any_key)?),
                "." => Kind::Dot,
                _ => match kind.parse::<Operator>() {
                    Ok(op) => Kind::Operator(op),
                    Err(()) => {
                        let op = fields.take("op").and_then(|value| match &value.datum {
                            Datum::Str(op) => Some(op.as_str()),
                            _ => None,
                        });
                        return Located::error(
                            kind_at,
                            removed_kind(kind, op).unwrap_or_else(|| {
                                format!("unknown node kind :{kind}: expected {KINDS}")
                            }),
                        );
                    }
                },
            };
            (kind, true)
        }
    };
    Ok((fields, kind, has_children))
}

/// Checks a node's children against its kind.
#[inline(never)]
fn check_node(kind: &Kind, children: &[Tree], fields: &Fields<'_>, first_at: usize) -> Parsed<()> {
    check_children(kind, children.len()).or_else(|expected| {
        Located::error(
            fields.at,
            format!(
                "a :{} node has {expected}, but this one has {} children",
                fields.kind,
                children.len()
            ),
        )
    })?;
    if *kind == Kind::Set && !matches!(children[0].kind, Kind::Sym(_) | Kind::Dot) {
        return Located::error(
            first_at,
            format!(
                "a :set node assigns to a :sym or a :. node, but its target is a :{} node",
                children[0].kind.name()
            ),
        );
    }
    Ok(())
}

/// Checks a child count against the kind, or describes the count it needs.
fn check_children(kind: &Kind, count: usize) -> std::result::Result<(), String> {
    let exactly = |n: usize, what: &str| {
        if count == n {
            Ok(())
        } else {
            Err(format!("{n} {what}"))
        }
    };
    let at_least = |n: usize, what: &str| {
        if count >= n {
            Ok(())
        } else {
            Err(format!("at least {n} {what}"))
        }
    };
    match kind {
        Kind::If => at_least(
            2,
            "children (a condition and a branch, more pairs, then an optional else)",
        ),
        Kind::Call => at_least(1, "child (the callee)"),
        Kind::Length => exactly(1, "child (the list)"),
        Kind::Fn { .. } | Kind::Do => at_least(1, "child (the body)"),
        Kind::Let(names) => at_least(
            names.len() + 1,
            "children (one value per name, then at least one body expression)",
        ),
        Kind::Local(_) | Kind::Var(_) => exactly(1, "child (the value)"),
        Kind::Set => exactly(2, "children (target, value)"),
        Kind::Each(_) => at_least(2, "children (the iterator, then the body)"),
        Kind::For(_) => at_least(4, "children (start, stop, step, then the body)"),
        Kind::Table(keys) => exactly(keys.len(), "children (one value per key)"),
        Kind::Dot => at_least(2, "children (the table, then the keys)"),
        Kind::Operator(op) => match op.arity() {
            arity if arity.allows(count) => Ok(()),
            arity if arity.max == Some(arity.min) => exactly(
                arity.min,
                if arity.min == 1 {
                    "child (the operand)"
                } else {
                    "children (the operands)"
                },
            ),
            arity => at_least(
                arity.min,
                if arity.min == 1 {
                    "child (the operand)"
                } else {
                    "children (the operands)"
                },
            ),
        },
        Kind::Int(_) | Kind::Bool(_) | Kind::Str(_) | Kind::List | Kind::Nil | Kind::Sym(_) => {
            Ok(())
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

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

    fn syntax_error(src: &str) -> (usize, usize, String) {
        match parse(src) {
            Err(Error::Syntax {
                line,
                column,
                message,
            }) => (line, column, message),
            other => panic!("expected a syntax error for {src:?}, got {other:?}"),
        }
    }

    async fn entity_count(db: &Database) -> i64 {
        sqlx::query_scalar("SELECT count(*) FROM entities")
            .fetch_one(&db.pool)
            .await
            .unwrap()
    }

    #[tokio::test]
    async fn export_import_export_is_identical() -> Result<()> {
        let db = Database::open_in_memory().await?;
        let root = corpus(&db).await?;
        let exported = db.export(root).await?;
        for kind in [
            ":int", ":bool", ":str", ":sym", ":if", ":fn", ":call", ":let", ":list", ":length",
            "\".\"", "\"//\"",
        ] {
            assert!(exported.contains(&format!(":kind {kind}")), "{kind}");
        }

        let copy = Database::open_in_memory().await?;
        let imported = copy.import(&exported).await?;
        assert_eq!(copy.export(imported).await?, exported);

        // Importing into a store that already has nodes works the same.
        let again = db.import(&exported).await?;
        assert_ne!(again, root);
        assert_eq!(db.export(again).await?, exported);
        Ok(())
    }

    #[tokio::test]
    async fn import_numbers_children_first() -> Result<()> {
        let db = Database::open_in_memory().await?;
        let root = db
            .import_tree("{:kind \"+\" :children [{:kind :int :value 1} {:kind :int :value 2}]}")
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
    fn reports_where_the_input_is_wrong() {
        let cases: &[(&str, (usize, usize), &str)] = &[
            ("", (1, 1), "unexpected end of file"),
            ("{:kind :int :value 1", (1, 1), "this `{` is never closed"),
            (
                "{:kind :list :children [",
                (1, 24),
                "this `[` is never closed",
            ),
            (
                "{:kind :str :value \"ab",
                (1, 20),
                "this string is never closed",
            ),
            (
                "{:kind :int :value 1} x",
                (1, 23),
                "unexpected text after the tree",
            ),
            (
                "{:kind :int :value 1}}",
                (1, 22),
                "unexpected text after the tree",
            ),
            ("{:kind :int :value}", (1, 13), "has no value after it"),
            ("{:kind :int 1 2}", (1, 13), "table keys must be strings"),
            (
                "(+ 1 2)",
                (1, 1),
                "the only list accepted is (- -9223372036854775807 1)",
            ),
            ("(", (1, 1), "this `(` is never closed"),
            (
                "{:kind :int :value (- -9223372036854775807 1",
                (1, 20),
                "this `(` is never closed",
            ),
            (
                "{:kind :int :value (- -9223372036854775807 2)}",
                (1, 20),
                "the only list accepted",
            ),
            ("{:kind :int :value )}", (1, 20), "unexpected `)`"),
            ("{:kind :int :value 1.5}", (1, 20), "unexpected `1.5`"),
            ("{:kind :int :value nil}", (1, 20), "unexpected `nil`"),
            ("{:kind : :value 1}", (1, 8), "needs a word after it"),
            (
                "{:kind :int :value 99999999999999999999}",
                (1, 20),
                "doesn't fit in 64 bits",
            ),
            ("{:kind :str :value \"\\q\"}", (1, 21), "unknown escape \\q"),
            ("{:kind :str :value \"\\256\"}", (1, 21), "past 255"),
            ("{:kind :str :value \"\\xg0\"}", (1, 21), "two hex digits"),
            (
                "{:kind :str :value \"\\u{zz}\"}",
                (1, 21),
                "code point in braces",
            ),
            ("{:kind :str :value \"\\255\"}", (1, 20), "valid UTF-8"),
            ("[1 2]", (1, 1), "expected a node table"),
            ("{:value 1}", (1, 1), "has no :kind"),
            ("{:kind 3}", (1, 8), ":kind must be a string"),
            (
                "{:kind :float :value 1}",
                (1, 8),
                "unknown node kind :float",
            ),
            (
                "{:kind :int :kind :int :value 1}",
                (1, 13),
                "duplicate key :kind",
            ),
            ("{:kind :int}", (1, 1), "needs a :value field"),
            (
                "{:kind :int :value true}",
                (1, 20),
                "must be an integer, not a boolean",
            ),
            ("{:kind :bool :value 1}", (1, 21), "must be true or false"),
            (
                "{:kind :str :value :s :extra 1}",
                (1, 23),
                "has no :extra field",
            ),
            (
                "{:kind :int :value 1 :children []}",
                (1, 22),
                "a :int node has no :children field",
            ),
            ("{:kind :if}", (1, 1), "needs a :children field"),
            (
                "{:kind :if :children {}}",
                (1, 22),
                ":children must be a sequence",
            ),
            (
                "{:kind :if :children [{:kind :int :value 1}]}",
                (1, 1),
                "a :if node has at least 2 children (a condition and a branch, more pairs, then an optional else), but this one has 1",
            ),
            (
                "{:kind :call :children []}",
                (1, 1),
                "at least 1 child (the callee)",
            ),
            (
                "{:kind :fn :params \"n\" :children []}",
                (1, 20),
                "sequence of names",
            ),
            (
                "{:kind :fn :params [1] :children []}",
                (1, 21),
                "a name must be a string",
            ),
            (
                "{:kind :fn :params [\"n\" \"n\"] :children [{:kind :int :value 1}]}",
                (1, 25),
                "duplicate name n",
            ),
            (
                "{:kind :let :names [] :children [{:kind :int :value 1}]}",
                (1, 1),
                "at least one name",
            ),
            (
                "{:kind :list\n :children [{:kind :int :value 1}\n            {:kind :int}]}",
                (3, 13),
                "needs a :value field",
            ),
        ];
        for (src, (line, column), needle) in cases {
            let (l, c, message) = syntax_error(src);
            assert!(message.contains(needle), "{src:?}: {message:?}");
            assert_eq!((l, c), (*line, *column), "{src:?}: {message}");
        }
    }

    #[test]
    fn columns_count_characters_not_bytes() {
        let (line, column, _) = syntax_error("{:kind :str :value \"\u{e9}\" :x 1}");
        assert_eq!((line, column), (1, 24));
    }

    /// `levels` nested one-element lists around an int.
    fn nested_lists(levels: usize) -> String {
        let open = "{:kind :list :children [".repeat(levels);
        format!("{open}{{:kind :int :value 1}}{}", "]}".repeat(levels))
    }

    #[tokio::test]
    async fn imports_and_exports_trees_at_the_depth_limit() -> Result<()> {
        let db = Database::open_in_memory().await?;
        let root = db.import_tree(&nested_lists(MAX_DEPTH / 2)).await?;
        assert!(db.export_tree(root).await?.ends_with(&format!(
            "{{:kind :int :value 1}}{}",
            "\n]}".repeat(MAX_DEPTH / 2)
        )));
        Ok(())
    }

    #[test]
    fn rejects_nesting_past_the_limit() {
        let (_, _, message) = syntax_error(&nested_lists(MAX_DEPTH / 2 + 1));
        assert!(message.contains("nest more than 512 deep"), "{message}");
        let (_, _, message) = syntax_error(&"[".repeat(100_000));
        assert!(message.contains("nest more than 512 deep"), "{message}");
    }

    #[tokio::test]
    async fn a_bad_tree_inserts_nothing() -> Result<()> {
        let db = Database::open_in_memory().await?;
        let bad = "{:kind :list :children [{:kind :int :value 1} {:kind :sym :name \"2x\"}]}";
        assert!(matches!(
            db.import_tree(bad).await,
            Err(Error::Syntax { .. })
        ));
        // An old kind deep in a tree is refused the same way.
        let old = "{:kind :list :children [{:kind :int :value 1} {:kind :var :name \"x\"}]}";
        assert!(matches!(
            db.import_tree(old).await,
            Err(Error::Syntax { .. })
        ));
        assert_eq!(entity_count(&db).await, 0);
        Ok(())
    }

    #[tokio::test]
    async fn import_needs_the_header_that_export_writes() -> Result<()> {
        let db = Database::open_in_memory().await?;
        let tree = "{:kind :let :names [\"a\"] :children [{:kind :int :value 1} {:kind :sym :name \"a\"}]}";
        // Without the header, a let reads as one from before the Fennel
        // subset, however it is laid out, and nothing is inserted.
        for src in [
            tree.to_string(),
            format!("\n{HEADER}\n{tree}"),
            format!("; {tree}"),
        ] {
            assert!(
                matches!(db.import(&src).await, Err(Error::MissingHeader)),
                "{src}"
            );
        }
        assert!(matches!(
            db.import(&format!(";; al export format 3\n{tree}")).await,
            Err(Error::OtherFormat(v)) if v == "3"
        ));
        assert_eq!(entity_count(&db).await, 0);

        let root = db.import(&format!("{HEADER}\n{tree}")).await?;
        let exported = db.export(root).await?;
        assert_eq!(
            exported,
            format!("{HEADER}\n{}", db.export_tree(root).await?)
        );
        assert!(exported.starts_with(&format!("{HEADER}\n{{:kind :let ")));
        let message = Error::MissingHeader.to_string();
        assert!(
            message.contains(
                "so it isn't an `al export` file, and `al import` reads only those, not Fennel source"
            ),
            "{message}"
        );
        Ok(())
    }

    #[test]
    fn refuses_old_kinds_naming_the_fennel_form_to_use() {
        let int = "{:kind :int :value 1}";
        let two = format!("[{int} {int}]");
        let cases: Vec<(String, &str)> = vec![
            (
                format!("{{:kind :op :op \"+\" :children {two}}}"),
                "Al's `op` node kind is gone: use the operator as the kind, here {:kind \"+\" :children [...]}",
            ),
            (
                format!("{{:kind :op :op \"==\" :children {two}}}"),
                "here {:kind \"=\" :children [...]}, since Fennel spells == as =",
            ),
            (
                format!("{{:kind :op :op \"!=\" :children {two}}}"),
                "here {:kind \"not=\" :children [...]}, since Fennel spells != as not=",
            ),
            (
                format!("{{:kind :op :op \"/\" :children {two}}}"),
                "here {:kind \"//\" :children [...]}, since Al's / floored and Fennel's / divides to a float",
            ),
            (
                format!("{{:kind :op :op \"%\" :children {two}}}"),
                "as in {:kind \"+\" :children [...]}, with = and not= for == and !=, and // for Al's flooring /",
            ),
            (
                format!("{{:kind :strop :op \"..\" :children {two}}}"),
                "Al's `strop` node kind is gone: use the operator as the kind, here {:kind \"..\" :children [...]}",
            ),
            (
                format!("{{:kind :strop :op \"int->string\" :children [{int}]}}"),
                "Fennel has no int->string, so call tostring: {:kind :call :children [{:kind :sym :name \"tostring\"} ...]}",
            ),
            (
                format!("{{:kind :strop :op \"string->fennel\" :children [{int}]}}"),
                "Fennel has no string->fennel, so define a function that quotes with string.gsub",
            ),
            (
                // Al's var was a reference, with no value.
                "{:kind :var :name \"x\"}".to_string(),
                "Al's old var, a reference with no value, is now a sym: {:kind :sym :name \"x\"}",
            ),
            (
                format!("{{:kind :index :children {two}}}"),
                "Al's `index` node kind is gone: use \".\": {:kind \".\" :children [list index]}",
            ),
            (
                format!("{{:kind :field :name \"kind\" :children [{int}]}}"),
                "Al's `field` node kind is gone: use \".\" with a :str key",
            ),
            (
                format!("{{:kind :concat :children {two}}}"),
                "Al's `concat` node kind is gone: Fennel has no ++, so build a new list with each and table.insert",
            ),
            (
                format!("{{:kind \"==\" :children {two}}}"),
                "unknown node kind :==: Fennel spells it =, as in {:kind \"=\" :children [...]}",
            ),
            (
                format!("{{:kind \"!=\" :children {two}}}"),
                "unknown node kind :!=: Fennel spells it not=",
            ),
        ];
        for (src, needle) in &cases {
            let (line, column, message) = syntax_error(src);
            assert!(message.contains(needle), "{src}: {message}");
            // The error points at the kind.
            assert_eq!((line, column), (1, 8), "{src}: {message}");
        }
    }

    #[test]
    fn error_message_names_line_and_column() {
        let err = parse("{:kind :nope}").unwrap_err();
        assert_eq!(
            err.to_string(),
            "line 1, column 8: unknown node kind :nope: expected int, bool, str, nil, sym, if, call, list, length, fn, let, do, local, var, set, each, for, table, \".\", or a Fennel operator such as \"+\""
        );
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
    async fn fennel_forms_export_import_export_is_identical() -> Result<()> {
        let db = Database::open_in_memory().await?;
        let root = fennel_corpus(&db).await?;
        let exported = db.export(root).await?;
        for kind in [
            ":nil", ":sym", ":fn", ":let", ":do", ":local", ":var", ":set", ":each", ":for",
            ":table", ":if", ":call", ":list", ":length", "\".\"",
        ] {
            assert!(exported.contains(&format!(":kind {kind}")), "{kind}");
        }
        for op in crate::operator::ALL {
            assert!(
                exported.contains(&format!(":kind {}", crate::export::kind_key(op.as_str()))),
                "{op}"
            );
        }

        let copy = Database::open_in_memory().await?;
        let imported = copy.import(&exported).await?;
        assert_eq!(copy.export(imported).await?, exported);

        // Fennel reads the export as the table it describes.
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

    #[test]
    fn refuses_macro_forms_wherever_a_symbol_goes() {
        let body = "{:kind :nil}";
        let cases = [
            "{:kind :sym :name \"macro\"}".to_string(),
            "{:kind :sym :name \"macros.x\"}".to_string(),
            "{:kind :call :children [{:kind :sym :name \"import-macros\"}]}".to_string(),
            format!("{{:kind :fn :name \"eval-compiler\" :params [] :children [{body}]}}"),
            format!("{{:kind :fn :params [\"macros\"] :children [{body}]}}"),
            format!("{{:kind :let :names [\"macro\"] :children [{body} {body}]}}"),
            format!("{{:kind :local :name \"import-macros\" :children [{body}]}}"),
            format!("{{:kind :var :name \"eval-compiler\" :children [{body}]}}"),
            format!("{{:kind :each :names [\"macro\"] :children [{body} {body}]}}"),
            format!("{{:kind :for :name \"macros\" :children [{body} {body} {body} {body}]}}"),
        ];
        for src in cases {
            let (_, _, message) = syntax_error(&src);
            assert!(message.contains("Al has no macros"), "{src}: {message}");
        }
        // A macro form as a kind is just an unknown kind.
        let (_, _, message) = syntax_error("{:kind :macro :children []}");
        assert!(message.contains("unknown node kind :macro"), "{message}");
    }

    #[test]
    fn reports_bad_fennel_forms() {
        let nil = "{:kind :nil}";
        let cases: Vec<(String, (usize, usize), &str)> = vec![
            ("{:kind :sym :name \"if\"}".into(), (1, 19), "special form"),
            (
                "{:kind :sym :name \"2x\"}".into(),
                (1, 19),
                "invalid symbol",
            ),
            (
                "{:kind :sym :name \"nil\"}".into(),
                (1, 19),
                "Fennel literal",
            ),
            (
                format!("{{:kind :local :name \"a.b\" :children [{nil}]}}"),
                (1, 21),
                "multi-symbol",
            ),
            (
                format!("{{:kind :set :children [{{:kind :int :value 1}} {nil}]}}"),
                (1, 24),
                "its target is a :int node",
            ),
            (
                format!("{{:kind :set :children [{nil}]}}"),
                (1, 1),
                "2 children (target, value)",
            ),
            (
                format!("{{:kind :table :keys [\"a\" \"a\"] :children [{nil} {nil}]}}"),
                (1, 26),
                "duplicate key \"a\"",
            ),
            (
                "{:kind :table :keys [\"a\"] :children []}".to_string(),
                (1, 1),
                "1 children (one value per key)",
            ),
            (
                format!("{{:kind :each :names [] :children [{nil} {nil}]}}"),
                (1, 1),
                "at least one name",
            ),
            (
                format!("{{:kind :for :name \"i\" :children [{nil} {nil} {nil}]}}"),
                (1, 1),
                "at least 4 children (start, stop, step, then the body)",
            ),
            (
                "{:kind :fn :params [] :children []}".into(),
                (1, 1),
                "at least 1 child (the body)",
            ),
            (
                format!("{{:kind :let :names [\"a\"] :children [{nil}]}}"),
                (1, 1),
                "then at least one body expression",
            ),
            (
                format!("{{:kind \"%\" :children [{nil}]}}"),
                (1, 1),
                "has 2 children (the operands)",
            ),
            (
                format!("{{:kind :not :children [{nil} {nil}]}}"),
                (1, 1),
                "has 1 child (the operand)",
            ),
            (
                format!("{{:kind \".\" :children [{nil}]}}"),
                (1, 1),
                "the table, then the keys",
            ),
            (
                "{:kind \"==\" :children []}".into(),
                (1, 8),
                "unknown node kind :==: Fennel spells it =",
            ),
            (
                format!("{{:kind :fn :name 3 :params [] :children [{nil}]}}"),
                (1, 18),
                ":name must be a string",
            ),
            (
                "{:kind :nil :value 1}".into(),
                (1, 13),
                "has no :value field",
            ),
        ];
        for (src, (line, column), needle) in &cases {
            let (l, c, message) = syntax_error(src);
            assert!(message.contains(needle), "{src:?}: {message:?}");
            assert_eq!((l, c), (*line, *column), "{src:?}: {message}");
        }
    }
}
