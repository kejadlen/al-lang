//! Fennel symbols, for the Fennel-form node kinds.
//!
//! A symbol is one or more fields joined by `.`, as in `n`, `compile-node`,
//! `empty?`, or the multi-symbol `table.insert`. Each field starts with an
//! ASCII letter or `_`, then has letters, digits, and `_ - ! ? * + < > = / %`.
//! That is a subset of what Fennel reads as a symbol, so every symbol here
//! means the same to Fennel, and Lua's standard library is reachable by its
//! own names (`tostring`, `string.format`). The compiled Fennel uses each
//! symbol as it is, with no prefix.
//!
//! A symbol that binds a name (a parameter, a `let`, `local`, `var`,
//! `each`, or `for` name, or a function's own name) must be a single field,
//! because Fennel can't bind a multi-symbol. A reference (a `sym` node) may
//! be a multi-symbol.
//!
//! Fennel's special forms and built-in macros can't be symbols, since
//! Fennel rejects binding them or using them as values; Al's node kinds
//! stand for the ones it supports. The macro forms (`macro`, `macros`,
//! `import-macros`, `eval-compiler`, and the rest of [`MACRO_FORMS`]) get
//! their own error, because Al has no macros at all. Neither can a symbol
//! be `nil`, `true`, or `false`, which Fennel reads as literals.

use std::fmt;

/// The forms that exist only to define, expand, or run macros and other
/// compile-time code. Al has no macros, so these are refused everywhere.
pub const MACRO_FORMS: &[&str] = &[
    "macro",
    "macros",
    "import-macros",
    "require-macros",
    "eval-compiler",
    "macrodebug",
    "quote",
    "unquote",
];

/// Fennel 1.6's other special forms and built-in macros, the rest of what
/// `(fennel.syntax)` lists as special or macro. Only those spelled with
/// symbol characters matter here; `#`, `:`, `^`, `~=`, `?.` and the
/// operators that start with one can't be read as a symbol anyway.
pub const SYNTAX_FORMS: &[&str] = &[
    // Special forms.
    "%",
    "*",
    "+",
    "-",
    ".",
    "..",
    "/",
    "//",
    "<",
    "<=",
    "=",
    ">",
    ">=",
    "and",
    "band",
    "bnot",
    "bor",
    "bxor",
    "comment",
    "do",
    "each",
    "fn",
    "for",
    "global",
    "hashfn",
    "if",
    "include",
    "length",
    "let",
    "local",
    "lshift",
    "lua",
    "not",
    "not=",
    "or",
    "pick-values",
    "rshift",
    "set",
    "set-forcibly!",
    "tail!",
    "tset",
    "values",
    "var",
    "while",
    // Built-in macros.
    "accumulate",
    "assert-repl",
    "case",
    "case-try",
    "collect",
    "doto",
    "faccumulate",
    "fcollect",
    "icollect",
    "lambda",
    "match",
    "match-try",
    "partial",
    "pick-args",
    "when",
    "with-open",
];

/// Read as literals by Fennel, so never symbols.
const LITERALS: &[&str] = &["nil", "true", "false"];

#[derive(Debug, Clone, PartialEq, Eq, Hash)]
pub struct Symbol(String);

#[derive(Debug, Clone, PartialEq, Eq, thiserror::Error)]
pub enum SymbolError {
    #[error(
        "invalid symbol {0:?}: each field starts with a letter or _ and has letters, digits, and _-!?*+<>=/%, with . between the fields of a multi-symbol (for example `n`, `empty?`, or `table.insert`)"
    )]
    Malformed(String),
    #[error(
        "`{0}` is a Fennel macro form, and Al has no macros: a program is the tree in the store, and a macro would run a different program from the one stored"
    )]
    Macro(String),
    #[error(
        "`{0}` is a Fennel special form or built-in macro, so it can't be a name; where Al supports the form, it is a node kind of its own"
    )]
    Syntax(String),
    #[error("`{0}` is a Fennel literal, so it can't be a name")]
    Literal(String),
    #[error(
        "{0:?} is a multi-symbol, which can name a field but can't be bound; bind a plain symbol such as `x`"
    )]
    MultiSymbol(String),
}

impl AsRef<str> for Symbol {
    fn as_ref(&self) -> &str {
        &self.0
    }
}

impl Symbol {
    /// A symbol that refers to a value: a plain symbol or a multi-symbol.
    pub fn reference(s: &str) -> Result<Self, SymbolError> {
        let fields: Vec<&str> = s.split('.').collect();
        if !fields.iter().all(|field| well_formed(field)) {
            // `..` and `.` are well-known forms, so name them as such.
            return Err(classify(s).unwrap_or_else(|| SymbolError::Malformed(s.to_string())));
        }
        // The first field is what Fennel looks up, so `macros.x` is as
        // much a macro form as `macros`.
        if let Some(err) = classify(fields[0]).or_else(|| classify(s)) {
            return Err(match err {
                SymbolError::Macro(_) => SymbolError::Macro(fields[0].to_string()),
                other => other,
            });
        }
        Ok(Self(s.to_string()))
    }

    /// A symbol that a form binds: a plain symbol, not a multi-symbol.
    pub fn binding(s: &str) -> Result<Self, SymbolError> {
        let symbol = Self::reference(s)?;
        if s.contains('.') {
            return Err(SymbolError::MultiSymbol(s.to_string()));
        }
        Ok(symbol)
    }

    pub fn as_str(&self) -> &str {
        &self.0
    }
}

fn well_formed(field: &str) -> bool {
    let mut bytes = field.bytes();
    bytes
        .next()
        .is_some_and(|b| b.is_ascii_alphabetic() || b == b'_')
        && bytes.all(|b| b.is_ascii_alphanumeric() || b"_-!?*+<>=/%".contains(&b))
}

/// The error for a word that is Fennel syntax or a literal, if it is one.
fn classify(s: &str) -> Option<SymbolError> {
    if MACRO_FORMS.contains(&s) {
        Some(SymbolError::Macro(s.to_string()))
    } else if SYNTAX_FORMS.contains(&s) {
        Some(SymbolError::Syntax(s.to_string()))
    } else if LITERALS.contains(&s) {
        Some(SymbolError::Literal(s.to_string()))
    } else {
        None
    }
}

impl fmt::Display for Symbol {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        f.write_str(&self.0)
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::process::Command;

    #[test]
    fn accepts_fennel_symbols() {
        for s in [
            "n",
            "compile-node",
            "empty?",
            "set!",
            "a->b",
            "x*",
            "_",
            "_G",
            "tostring",
            "string.format",
            "node.children",
            "a.b-c.d?",
            "Upper",
            "a/b%c=d<e>f+",
            "step2",
        ] {
            assert_eq!(Symbol::reference(s).unwrap().as_str(), s);
        }
    }

    #[test]
    fn rejects_malformed() {
        for s in [
            "", "2x", "-x", "a..b", ".a", "a.", "a b", "a:b", "a\"b", "a#", "é", "a$", "a&b", "a~",
            "@a", "a,b", "a;b", "a'b", "a`b",
        ] {
            assert_eq!(
                Symbol::reference(s),
                Err(SymbolError::Malformed(s.to_string())),
                "{s:?}"
            );
        }
    }

    #[test]
    fn binding_refuses_multi_symbols() {
        assert_eq!(Symbol::binding("acc").unwrap().as_str(), "acc");
        assert_eq!(
            Symbol::binding("table.insert"),
            Err(SymbolError::MultiSymbol("table.insert".to_string()))
        );
    }

    #[test]
    fn rejects_macro_forms_with_their_own_error() {
        for &s in MACRO_FORMS {
            assert_eq!(Symbol::reference(s), Err(SymbolError::Macro(s.to_string())));
            assert_eq!(Symbol::binding(s), Err(SymbolError::Macro(s.to_string())));
        }
        assert_eq!(
            Symbol::reference("macros.x"),
            Err(SymbolError::Macro("macros".to_string()))
        );
        let message = SymbolError::Macro("import-macros".to_string()).to_string();
        assert!(message.contains("Al has no macros"), "{message}");
    }

    #[test]
    fn rejects_syntax_and_literals() {
        for s in [
            "if", "let", "fn", "when", "match", "length", "not=", "+", "..", ".",
        ] {
            assert_eq!(
                Symbol::reference(s),
                Err(SymbolError::Syntax(s.to_string())),
                "{s}"
            );
        }
        for &s in LITERALS {
            assert_eq!(
                Symbol::reference(s),
                Err(SymbolError::Literal(s.to_string()))
            );
        }
        assert_eq!(
            Symbol::reference("if.x"),
            Err(SymbolError::Syntax("if".to_string()))
        );
    }

    /// Every name `fennel` itself lists as a special form or macro is
    /// refused, so a new Fennel can't slip one past the lists above.
    #[test]
    fn refuses_everything_fennel_lists_as_syntax() {
        let output = Command::new("fennel")
            .args([
                "-e",
                "(let [fennel (require :fennel)] (each [k v (pairs (fennel.syntax))] (when (or v.special? v.macro?) (print k))))",
            ])
            .output()
            .expect("fennel on PATH");
        assert!(output.status.success());
        let names = String::from_utf8(output.stdout).unwrap();
        let mut count = 0;
        for name in names.lines() {
            count += 1;
            let err = Symbol::reference(name).unwrap_err();
            assert!(
                !matches!(err, SymbolError::Malformed(_)) || !well_formed(name),
                "{name} is refused only for its spelling"
            );
        }
        assert!(count > 50, "fennel listed {count} forms");
    }
}
