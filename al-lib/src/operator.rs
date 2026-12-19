//! Fennel's operators, for the Fennel-form node kinds.
//!
//! Each operator is a node kind of its own, named as Fennel spells it, so
//! `(+ a b c)` exports as `{:kind "+" :children [...]}`. They keep Fennel's
//! meaning: `/` is float division and `//` floor division, `=` and `not=`
//! compare, and `..` concatenates strings. `length` is the `length` kind,
//! a kind of its own rather than an operator.
//!
//! Fennel takes any number of operands for most of these. The store asks
//! for enough operands that the form isn't a degenerate one: two or more,
//! except one or more for `-` (one is negation), exactly two for `%`, and
//! exactly one for `not`.

use std::fmt;
use std::str::FromStr;

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Operator {
    Add,
    Sub,
    Mul,
    Div,
    FloorDiv,
    Mod,
    Concat,
    Eq,
    NotEq,
    Lt,
    Gt,
    Le,
    Ge,
    And,
    Or,
    Not,
}

/// How many operands an operator takes: at least `min`, and at most `max`
/// when there is a limit.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct Arity {
    pub min: usize,
    pub max: Option<usize>,
}

impl Arity {
    pub fn allows(self, count: usize) -> bool {
        count >= self.min && self.max.is_none_or(|max| count <= max)
    }
}

impl fmt::Display for Arity {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        let s = |n: usize| if n == 1 { "" } else { "s" };
        match self.max {
            Some(max) if max == self.min => write!(f, "exactly {max} operand{}", s(max)),
            Some(max) => write!(f, "{} to {max} operands", self.min),
            None => write!(f, "at least {} operand{}", self.min, s(self.min)),
        }
    }
}

pub const ALL: [Operator; 16] = [
    Operator::Add,
    Operator::Sub,
    Operator::Mul,
    Operator::Div,
    Operator::FloorDiv,
    Operator::Mod,
    Operator::Concat,
    Operator::Eq,
    Operator::NotEq,
    Operator::Lt,
    Operator::Gt,
    Operator::Le,
    Operator::Ge,
    Operator::And,
    Operator::Or,
    Operator::Not,
];

impl Operator {
    pub fn as_str(self) -> &'static str {
        match self {
            Self::Add => "+",
            Self::Sub => "-",
            Self::Mul => "*",
            Self::Div => "/",
            Self::FloorDiv => "//",
            Self::Mod => "%",
            Self::Concat => "..",
            Self::Eq => "=",
            Self::NotEq => "not=",
            Self::Lt => "<",
            Self::Gt => ">",
            Self::Le => "<=",
            Self::Ge => ">=",
            Self::And => "and",
            Self::Or => "or",
            Self::Not => "not",
        }
    }

    pub fn arity(self) -> Arity {
        let (min, max) = match self {
            Self::Sub => (1, None),
            Self::Mod => (2, Some(2)),
            Self::Not => (1, Some(1)),
            _ => (2, None),
        };
        Arity { min, max }
    }
}

impl FromStr for Operator {
    type Err = ();

    fn from_str(s: &str) -> Result<Self, Self::Err> {
        ALL.into_iter().find(|op| op.as_str() == s).ok_or(())
    }
}

impl fmt::Display for Operator {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        f.write_str(self.as_str())
    }
}

/// Every operator's spelling, for messages: `+, -, ..., or not`.
pub fn spellings() -> String {
    let names: Vec<&str> = ALL.iter().map(|op| op.as_str()).collect();
    format!(
        "{}, or {} (and length, the length kind)",
        names[..names.len() - 1].join(", "),
        names[names.len() - 1]
    )
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn spellings_round_trip() {
        for op in ALL {
            assert_eq!(op.as_str().parse::<Operator>(), Ok(op));
        }
        for s in ["==", "!=", "~=", "length", "#", "^"] {
            assert!(s.parse::<Operator>().is_err(), "{s}");
        }
    }

    #[test]
    fn arities() {
        assert!(Operator::Sub.arity().allows(1));
        assert!(!Operator::Add.arity().allows(1));
        assert!(Operator::Add.arity().allows(5));
        assert!(!Operator::Mod.arity().allows(3));
        assert_eq!(Operator::Not.arity().to_string(), "exactly 1 operand");
        assert_eq!(Operator::Mod.arity().to_string(), "exactly 2 operands");
        assert_eq!(Operator::Add.arity().to_string(), "at least 2 operands");
        assert_eq!(Operator::Sub.arity().to_string(), "at least 1 operand");
    }
}
