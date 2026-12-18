//! Identifiers for variables, function parameters, and let bindings.
//!
//! A name is lowercase kebab-case: ASCII letters and digits in words joined by
//! single hyphens, starting with a letter (`n`, `fact`, `compile-node`,
//! `step2`). The words `fn`, `let`, `if`, `true`, and `false` are reserved
//! because `show` uses them as syntax.
//!
//! Compiled Fennel prefixes every name with `al-`, so Al bindings can never
//! shadow, or be shadowed by, Fennel special forms and macros (`length`,
//! `match`, `fn`), Lua globals (`string`, `table`, `type`), or anything else
//! the compiler emits. A variable that is not bound by an enclosing `fn` or
//! `let` compiles to an unknown `al-` identifier, which Fennel rejects.

use std::fmt;
use std::str::FromStr;

const RESERVED: [&str; 5] = ["fn", "let", "if", "true", "false"];

/// The prefix compiled Fennel puts on every Al name.
pub const FENNEL_PREFIX: &str = "al-";

#[derive(Debug, Clone, PartialEq, Eq, Hash)]
pub struct Name(String);

#[derive(Debug, Clone, PartialEq, Eq, thiserror::Error)]
pub enum NameError {
    #[error(
        "invalid name {0:?}: use lowercase letters and digits in words joined by single hyphens, starting with a letter (for example `compile-node`)"
    )]
    Malformed(String),
    #[error("invalid name {0:?}: it is reserved (fn, let, if, true, and false are Al syntax)")]
    Reserved(String),
}

impl Name {
    pub fn as_str(&self) -> &str {
        &self.0
    }

    /// The Fennel symbol this name compiles to.
    pub fn fennel(&self) -> String {
        format!("{FENNEL_PREFIX}{}", self.0)
    }
}

impl FromStr for Name {
    type Err = NameError;

    fn from_str(s: &str) -> Result<Self, Self::Err> {
        let well_formed = s.split('-').all(|word| {
            !word.is_empty()
                && word
                    .bytes()
                    .all(|b| b.is_ascii_lowercase() || b.is_ascii_digit())
        }) && s.as_bytes().first().is_some_and(u8::is_ascii_lowercase);
        if !well_formed {
            return Err(NameError::Malformed(s.to_string()));
        }
        if RESERVED.contains(&s) {
            return Err(NameError::Reserved(s.to_string()));
        }
        Ok(Self(s.to_string()))
    }
}

impl fmt::Display for Name {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        f.write_str(&self.0)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn accepts_kebab_case() {
        for s in ["n", "fact", "compile-node", "step2", "a1-b2-c3"] {
            assert_eq!(s.parse::<Name>().unwrap().as_str(), s);
        }
    }

    #[test]
    fn rejects_malformed() {
        for s in [
            "", "-", "a-", "-a", "a--b", "2x", "Fact", "a_b", "a b", "a?", "é",
        ] {
            assert_eq!(
                s.parse::<Name>(),
                Err(NameError::Malformed(s.to_string())),
                "{s:?}"
            );
        }
    }

    #[test]
    fn rejects_reserved() {
        for s in RESERVED {
            assert_eq!(s.parse::<Name>(), Err(NameError::Reserved(s.to_string())));
        }
    }

    #[test]
    fn fennel_symbol_is_prefixed() {
        let name: Name = "compile-node".parse().unwrap();
        assert_eq!(name.fennel(), "al-compile-node");
    }
}
