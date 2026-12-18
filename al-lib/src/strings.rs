//! String literals and the string operations.
//!
//! A string is a Unicode text value. Its operations are:
//!
//! | Al               | Args | Result                                         | Fennel                |
//! |------------------|------|------------------------------------------------|-----------------------|
//! | `..`             | 2    | the first string followed by the second        | `(.. a b)`            |
//! | `int->string`    | 1    | an integer in decimal, such as `-42`           | `(tostring n)`        |
//! | `string->fennel` | 1    | Fennel source for the string, quotes included  | an inline `gsub`      |
//!
//! Equality is the ordinary `==` and `!=` operators, which compile to
//! Fennel's `=` and `not=`. Al is untyped, so the operations do not check
//! their arguments' types: Lua coerces numbers in `..`, and `int->string`
//! of a non-integer gives whatever `tostring` gives.
//!
//! `string->fennel` exists so a compiler written in Al can emit a string
//! literal: `string->fennel "a\"b"` is the six characters `"a\"b"`. It
//! escapes exactly as [`fennel_string`] does, so compiling a string literal
//! and running `string->fennel` on it agree.

use std::fmt;
use std::str::FromStr;

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum StringOp {
    Concat,
    IntToString,
    StringToFennel,
}

impl StringOp {
    pub fn arity(self) -> usize {
        match self {
            Self::Concat => 2,
            Self::IntToString | Self::StringToFennel => 1,
        }
    }

    pub fn as_str(self) -> &'static str {
        match self {
            Self::Concat => "..",
            Self::IntToString => "int->string",
            Self::StringToFennel => "string->fennel",
        }
    }

    /// The Fennel expression for this operation applied to compiled `args`.
    pub(crate) fn fennel(self, args: &[String]) -> String {
        match self {
            Self::Concat => format!("(.. {})", args.join(" ")),
            Self::IntToString => format!("(tostring {})", args[0]),
            // The inline function's locals (`s`, `r`, `c`) can't capture
            // anything in the argument, which is outside the function.
            Self::StringToFennel => format!(
                "((fn [s] (let [r (s:gsub \"[%c\\\"\\\\]\" \
                 (fn [c] (case c \"\\\"\" \"\\\\\\\"\" \"\\\\\" \"\\\\\\\\\" \"\\n\" \"\\\\n\" \
                 _ (string.format \"\\\\%03d\" (c:byte)))))] \
                 (.. \"\\\"\" r \"\\\"\"))) {})",
                args[0]
            ),
        }
    }
}

impl FromStr for StringOp {
    type Err = ();

    fn from_str(s: &str) -> Result<Self, Self::Err> {
        match s {
            ".." => Ok(Self::Concat),
            "int->string" => Ok(Self::IntToString),
            "string->fennel" => Ok(Self::StringToFennel),
            _ => Err(()),
        }
    }
}

impl fmt::Display for StringOp {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        f.write_str(self.as_str())
    }
}

/// `s` as a double-quoted Fennel (and Al `show`) string literal.
///
/// Backslash, double quote, and newline get their short escapes. Every other
/// control character, including carriage return, tab, and DEL, becomes a
/// three-digit decimal escape like `\009`, so a literal never contains a raw
/// control character and a following digit can't extend the escape. Other
/// text, including non-ASCII, passes through as UTF-8.
pub fn fennel_string(s: &str) -> String {
    let mut out = String::with_capacity(s.len() + 2);
    out.push('"');
    for c in s.chars() {
        match c {
            '"' => out.push_str("\\\""),
            '\\' => out.push_str("\\\\"),
            '\n' => out.push_str("\\n"),
            c if c.is_ascii_control() => out.push_str(&format!("\\{:03}", c as u32)),
            c => out.push(c),
        }
    }
    out.push('"');
    out
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::db::{Database, Error, Result};

    #[test]
    fn fennel_string_escapes() {
        assert_eq!(fennel_string(""), r#""""#);
        assert_eq!(fennel_string("a\"b\\c\nd"), r#""a\"b\\c\nd""#);
        assert_eq!(fennel_string("\r\t\u{1}7\u{7f}"), r#""\013\009\0017\127""#);
        assert_eq!(fennel_string("caf\u{e9}"), "\"caf\u{e9}\"");
    }

    #[tokio::test]
    async fn string_operations_are_validated() -> Result<()> {
        let db = Database::open_in_memory().await?;
        let a = db.insert_string("a").await?;
        assert!(matches!(
            db.insert_string_operation("..", &[a]).await,
            Err(Error::WrongStringOpArity {
                op: StringOp::Concat,
                expected: 2,
                actual: 1
            })
        ));
        assert!(matches!(
            db.insert_string_operation("int->string", &[a, a]).await,
            Err(Error::WrongStringOpArity { .. })
        ));
        assert!(matches!(
            db.insert_string_operation("upcase", &[a]).await,
            Err(Error::InvalidStringOp(_))
        ));
        assert!(matches!(
            db.insert_string_operation("string->fennel", &[999]).await,
            Err(Error::NonexistentChild(999))
        ));
        Ok(())
    }
}
