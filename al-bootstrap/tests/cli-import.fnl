;; How `al import` reads a file: with Fennel's reader, which doesn't run it,
;; into plain data, refusing anything else, then the checker and the store.
(local h (require :tests.support.harness))
(local {: al-ok : al-err : same : has} h)

(fn import [db text] (al-ok db :import :- {:stdin text}))
(fn refused [db text] (al-err db :import :- {:stdin text}))

[["any layout, comments, and key order read as the same tree"
  #(h.with-db (fn [db]
                (let [tidy (import db "{:kind :fn :params [\"n\"] :children [{:kind :sym :name \"n\"}]}")
                      loose (import db ";; identity\n{\"children\" [ { :name :n  :kind \"sym\" } ] ; the body\n :params [ :n ]\n :kind :fn}\n\n")]
                  (same (al-ok db :export tidy) (al-ok db :export loose)))))]

 ["the smallest integer's spelling is the one list it reads"
  #(h.with-db (fn [db]
                (each [_ spelling (ipairs ["(- -9223372036854775807 1)" "( -  -9223372036854775807\n1 )"])]
                  (same "{:kind :int :value (- -9223372036854775807 1)}"
                        (al-ok db :export (import db (.. "{:kind :int :value " spelling "}")))))
                (each [_ spelling (ipairs ["(- -9223372036854775807 2)" "(- 1 1)" "(- -9223372036854775807 1 1)" "(+ 1 2)"])]
                  (has (refused db (.. "{:kind :int :value " spelling "}"))
                       "the only list accepted is (- -9223372036854775807 1)" spelling))))]

 ["strings decode Lua's escapes"
  #(h.with-db (fn [db]
                (each [_ [text value] (ipairs [["\"\\a\\b\\f\\n\\r\\t\\v\\\\\\\"\\'\"" "\a\b\f\n\r\t\v\\\"'"]
                                               ["\"\\0097\\65\\x41\\u{e9}\"" "\t7AA\195\169"]
                                               ["\"line\\\nnext\"" "line\nnext"]
                                               ["\"\\195\\169\"" "\195\169"]])]
                  (let [id (import db (.. "{:kind :str :value " text "}"))
                        exported (al-ok db :export id)]
                    (same value (. ((. (require :fennel) :eval) exported) :value) text)))))]

 ["keywords read as Fennel reads them"
  #(h.with-db (fn [db]
                (each [_ word (ipairs ["a.b" "a/b" "+" "<=" "x?" "a-b" "%" "not="])]
                  (let [id (import db (.. "{:kind :str :value :" word "}"))]
                    (same (.. "{:kind :str :value \"" word "\"}") (al-ok db :export id))))))]

 ["it says what is wrong with the text, and inserts nothing"
  #(h.with-db (fn [db]
                (each [_ [text needle] (ipairs [["" "the file holds no tree"]
                                                ["{:kind :int :value 1" "expected closing delimiter }"]
                                                ["{:kind :list :children [" "expected closing delimiters }]"]
                                                ["{:kind :str :value \"ab" "expected closing delimiters }\""]
                                                ["{:kind :int :value 1} x" "unexpected text after the tree: a file holds one tree"]
                                                ["{:kind :int :value 1}}" "unexpected closing delimiter }"]
                                                ["{:kind :int :value}" "expected even number of values in table literal"]
                                                ["{:kind :int 1 2}" "table keys must be strings such as :kind, not 1"]
                                                ["{:kind :int :value nil}" "unexpected `nil`"]
                                                ["{:kind :int :value x}" "unexpected `x`: expected a table, sequence, string, :keyword, integer, true, or false"]
                                                ["{:kind :int :kind :int :value 1}" "duplicate key :kind"]
                                                ["{\"kind\" :int :kind :int :value 1}" "duplicate key :kind"]
                                                ;; The checker refuses what reads but isn't an int.
                                                ["{:kind :int :value 1.5}" "the :value of a :int node must be an integer, not a number"]
                                                ["{:kind :int :value 99999999999999999999}" "must be an integer, not a number"]])]
                  (let [err (refused db text)]
                    (has err "couldn't import -: " text)
                    (has err needle text)))
                (same "1" (al-ok db :insert-nil))))]

 ["a parse error names its line and column"
  #(h.with-db (fn [db] (has (refused db "{:kind :list\n :children [}") "-:2:12: Parse error")))]]
