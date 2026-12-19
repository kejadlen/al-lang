//! String literals.
//!
//! A string is a Unicode text value, any text at all. Fennel's own forms
//! work on them: `..` concatenates, `=` and `not=` compare, `length` counts
//! bytes, and Lua's library (`tostring`, `string.format`, `string.gsub`) is
//! reachable by name through a `sym`.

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

    #[test]
    fn fennel_string_escapes() {
        assert_eq!(fennel_string(""), r#""""#);
        assert_eq!(fennel_string("a\"b\\c\nd"), r#""a\"b\\c\nd""#);
        assert_eq!(fennel_string("\r\t\u{1}7\u{7f}"), r#""\013\009\0017\127""#);
        assert_eq!(fennel_string("caf\u{e9}"), "\"caf\u{e9}\"");
    }
}
