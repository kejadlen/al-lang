//! The Fennel-form node kinds through `compile` and `show`: each compiles to
//! the Fennel form it names, with symbols as written, and the show program
//! prints the same Fennel, so its text evaluates to the same value.

use std::process::Command;

use al_bootstrap::compile::compile_tree;
use al_bootstrap::show::show_tree;

/// Every Fennel-form kind:
///
/// ```fennel
/// (fn total [xs]
///   (var sum 0)
///   (each [_ v (ipairs xs)] (set sum (+ sum v)))
///   (for [i 1 3 1] (set sum (- sum (% i 2))))
///   (local t {:sum sum "a b" (// 7 2)})
///   (let [k (. t :sum) half (/ 1 2)]
///     (do (set t.k k) nil)
///     (if (not= k nil)
///         (.. "" (length xs) " " (* k 1) " " half " " (. t "a b") " " t.k)
///         (and (or (< 1 2) (> 1 2)) (<= 1 1) (>= 1 1) (= 1 1) (not true)))))
/// ```
const EVERY_KIND: &str = r#"
{:kind :fennel-fn :name "total" :params ["xs"] :children [
 {:kind :fennel-var :name "sum" :children [{:kind :int :value 0}]}
 {:kind :each :names ["_" "v"] :children [
  {:kind :call :children [{:kind :sym :name "ipairs"} {:kind :sym :name "xs"}]}
  {:kind :set :children [{:kind :sym :name "sum"}
                         {:kind "+" :children [{:kind :sym :name "sum"} {:kind :sym :name "v"}]}]}]}
 {:kind :for :name "i" :children [
  {:kind :int :value 1} {:kind :int :value 3} {:kind :int :value 1}
  {:kind :set :children [{:kind :sym :name "sum"}
                         {:kind "-" :children [{:kind :sym :name "sum"}
                                               {:kind "%" :children [{:kind :sym :name "i"} {:kind :int :value 2}]}]}]}]}
 {:kind :local :name "t" :children [
  {:kind :table :keys ["sum" "a b"] :children [
   {:kind :sym :name "sum"}
   {:kind "//" :children [{:kind :int :value 7} {:kind :int :value 2}]}]}]}
 {:kind :fennel-let :names ["k" "half"] :children [
  {:kind "." :children [{:kind :sym :name "t"} {:kind :str :value "sum"}]}
  {:kind "/" :children [{:kind :int :value 1} {:kind :int :value 2}]}
  {:kind :do :children [{:kind :set :children [{:kind :sym :name "t.k"} {:kind :sym :name "k"}]}
                        {:kind :nil}]}
  {:kind :if :children [
   {:kind "not=" :children [{:kind :sym :name "k"} {:kind :nil}]}
   {:kind ".." :children [
    {:kind :str :value ""}
    {:kind :length :children [{:kind :sym :name "xs"}]}
    {:kind :str :value " "}
    {:kind "*" :children [{:kind :sym :name "k"} {:kind :int :value 1}]}
    {:kind :str :value " "}
    {:kind :sym :name "half"}
    {:kind :str :value " "}
    {:kind "." :children [{:kind :sym :name "t"} {:kind :str :value "a b"}]}
    {:kind :str :value " "}
    {:kind :sym :name "t.k"}]}
   {:kind :and :children [
    {:kind :or :children [{:kind "<" :children [{:kind :int :value 1} {:kind :int :value 2}]}
                          {:kind ">" :children [{:kind :int :value 1} {:kind :int :value 2}]}]}
    {:kind "<=" :children [{:kind :int :value 1} {:kind :int :value 1}]}
    {:kind ">=" :children [{:kind :int :value 1} {:kind :int :value 1}]}
    {:kind "=" :children [{:kind :int :value 1} {:kind :int :value 1}]}
    {:kind :not :children [{:kind :bool :value true}]}]}]}]}]}
"#;

const EVERY_KIND_COMPILED: &str = concat!(
    r#"(fn total [xs] (var sum 0) (each [_ v (ipairs xs)] (set sum (+ sum v)))"#,
    r#" (for [i 1 3 1] (set sum (- sum (% i 2)))) (local t {"sum" sum "a b" (// 7 2)})"#,
    r#" (let [k (. t "sum") half (/ 1 2)] (do (set t.k k) nil)"#,
    r#" (if (not= k nil) (.. "" (length xs) " " (* k 1) " " half " " (. t "a b") " " t.k)"#,
    r#" (and (or (< 1 2) (> 1 2)) (<= 1 1) (>= 1 1) (= 1 1) (not true)))))"#,
);

/// Evaluates `(tostring (FUNCTION [1 2 3]))` with fennel.
fn apply_to_list(function: &str) -> String {
    let output = Command::new("fennel")
        .args([
            "--eval",
            &format!("(print (tostring ({function} [1 2 3])))"),
        ])
        .output()
        .expect("fennel must be on PATH (provided by the dev shell)");
    assert!(
        output.status.success(),
        "{function}\n{}",
        String::from_utf8_lossy(&output.stderr)
    );
    String::from_utf8(output.stdout).unwrap().trim().to_string()
}

#[test]
fn every_kind_compiles_to_its_fennel_form() {
    let compiled = compile_tree(EVERY_KIND).unwrap();
    assert_eq!(compiled, EVERY_KIND_COMPILED);
    // sum is 6, less 1 % 2 + 2 % 2 + 3 % 2, so k is 4; (// 7 2) is 3.
    assert_eq!(apply_to_list(&compiled), "3 4 0.5 3 4");
}

#[test]
fn every_kind_shows_as_the_fennel_it_compiles_to() {
    // The one difference is the shared length kind, which shows as `#`.
    let shown = show_tree(EVERY_KIND).unwrap();
    assert_eq!(shown, EVERY_KIND_COMPILED.replace("(length xs)", "(# xs)"));
    assert_eq!(apply_to_list(&shown), "3 4 0.5 3 4");
}

#[test]
fn an_anonymous_fn_and_an_empty_table() {
    let tree = r#"{:kind :fennel-fn :params [] :children [{:kind :table :keys [] :children []}]}"#;
    assert_eq!(compile_tree(tree).unwrap(), "(fn [] {})");
    assert_eq!(show_tree(tree).unwrap(), "(fn [] {})");
}

#[test]
fn table_keys_are_quoted_as_fennel_strings() {
    let tree = r#"{:kind :table :keys ["a\"b" "c\nd"] :children [{:kind :int :value 1} {:kind :int :value 2}]}"#;
    assert_eq!(compile_tree(tree).unwrap(), r#"{"a\"b" 1 "c\nd" 2}"#);
    assert_eq!(show_tree(tree).unwrap(), r#"{"a\"b" 1 "c\nd" 2}"#);
}

#[test]
fn the_smallest_integer_shows_as_fennel_reads_it() {
    let tree = "{:kind :int :value (- -9223372036854775807 1)}";
    assert_eq!(show_tree(tree).unwrap(), "(- -9223372036854775807 1)");
}

/// The examples in examples.fnl for the Fennel-form kinds, which `just
/// bootstrap` runs compiled, give the same values when their shown text is
/// run instead.
#[test]
fn shown_examples_give_their_values() {
    let dir = env!("CARGO_MANIFEST_DIR");
    let source = format!(
        r#"(local fennel (require :fennel))
(local show (fennel.dofile "{dir}/show.fnl"))
(var count 0)
(each [_ example (ipairs (fennel.dofile "{dir}/examples.fnl"))]
  (when (example.name:find "^Fennel forms: ")
    (set count (+ count 1))
    (let [shown (show example.program)
          (ok value) (pcall fennel.eval shown)]
      (when (or (not ok) (not= (tostring value) example.value))
        (print (.. example.name ": " shown " gives " (tostring value)
                   ", not " example.value))))))
(print count)"#
    );
    let output = Command::new("fennel")
        .args(["--eval", &source])
        .output()
        .expect("fennel must be on PATH (provided by the dev shell)");
    assert!(
        output.status.success(),
        "{}",
        String::from_utf8_lossy(&output.stderr)
    );
    let stdout = String::from_utf8(output.stdout).unwrap();
    let lines: Vec<&str> = stdout.lines().filter(|l| !l.is_empty()).collect();
    let (count, wrong) = lines.split_last().unwrap();
    assert!(wrong.is_empty(), "{}", wrong.join("\n"));
    assert_eq!(*count, "11");
}
