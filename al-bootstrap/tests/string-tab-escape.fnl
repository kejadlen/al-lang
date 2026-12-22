;; Tests of string->fennel escaping a tab as \t.
(local h (require :tests.support.harness))
(local tree (require :tests.support.from-fennel))
(local check (require :check))
(local show (require :show))
(local {: same : has : evaluate : al-ok : al-err} h)

;; A table whose first key has a tab, holding a str with a tab before a digit
;; and other control characters, and a key with a newline.
(local export-text
  "{:kind :table :keys [\"a\\tb\" \"n\\nl\"] :children [{:kind :str :value \"\\t7\\r\\001\"} {:kind :nil}]}")

(local symbol-rule
  ": each field starts with a letter or _ and has letters, digits, and _-!?*+<>=/%, with . between the fields of a multi-symbol (for example `n`, `empty?`, or `table.insert`)")

(fn bytes [s] (table.concat [(string.byte s 1 -1)] ","))

[["al compile writes a tab as \\t, in values and keys alike"
  #(h.with-db (fn [db]
                (let [id (al-ok db :import "-" {:stdin export-text})
                      src (al-ok db :compile id)]
                  (same "{\"a\\tb\" \"\\t7\\013\\001\" \"n\\nl\" nil}" src)
                  (same (bytes "\t7\r\001")
                        (evaluate (.. "(let [t " src "] (table.concat [(string.byte (. t \"a\\tb\") 1 -1)] \",\"))"))))))]

 ["al show writes a tab as \\t, in values and keys alike"
  #(h.with-db (fn [db]
                (let [id (al-ok db :import "-" {:stdin export-text})]
                  (same "{\"a\\tb\" \"\\t7\\013\\001\" \"n\\nl\" nil}" (al-ok db :show id))
                  (same "(unknown-node-kind \"x\\ty\")" (show {:kind "x\ty"})))))]

 ["al export writes a tab as \\t, and al import reads it back"
  #(h.with-db (fn [db]
                (let [id (al-ok db :import "-" {:stdin export-text})
                      exported (al-ok db :export id)
                      again (al-ok db :export (al-ok db :import "-" {:stdin exported}))]
                  (same (.. "{:kind :table\n"
                            " :keys [\"a\\tb\" \"n\\nl\"]\n"
                            " :children [; \"a\\tb\"\n"
                            "            {:kind :str :value \"\\t7\\013\\001\"}\n"
                            "            ; \"n\\nl\"\n"
                            "            {:kind :nil}]}")
                        exported)
                  (same exported again))))]

 ["al tree and al path write a tab as \\t, in str lines and table keys"
  #(h.with-db (fn [db]
                (let [id (al-ok db :import "-" {:stdin export-text})]
                  (same "3 table\n1   1 \"a\\tb\": str \"\\t7\\013\\001\"\n2   2 \"n\\nl\": nil"
                        (al-ok db :tree id))
                  (same "3 table\n1   1 \"a\\tb\": str \"\\t7\\013\\001\"" (al-ok db :path "1")))))]

 ["the checker quotes a duplicate key, an invalid symbol, and a path's table key with a tab as \\t"
  #(let [nil-node {:kind :nil}]
     (same "duplicate key \"a\\tb\": the keys in :keys must differ\ntable"
           (check {:kind :table :keys ["a\tb" "a\tb"] :children [nil-node nil-node]}))
     (same (.. "invalid symbol \"x\\ty\"" symbol-rule "\ntable\n  1 \"a\\tb\": sym")
           (check {:kind :table :keys ["a\tb"] :children [{:kind :sym :name "x\ty"}]}))
     (h.with-db (fn [db]
                  (has (al-err db :import "-"
                               {:stdin "{:kind :table :keys [\"a\\tb\" \"a\\tb\"] :children [{:kind :nil} {:kind :nil}]}"})
                       "duplicate key \"a\\tb\": the keys in :keys must differ"))))]

 ["other control characters keep their decimal escapes"
  #(h.with-db (fn [db]
                (let [id (al-ok db :import "-"
                                {:stdin "{:kind :table :keys [\"r\\r\"] :children [{:kind :str :value \"q\\\"b\\\\n\\n\\r\\001\\127\"}]}"})
                      value "\"q\\\"b\\\\n\\n\\013\\001\\127\""
                      literal (.. "{\"r\\013\" " value "}")]
                  (same literal (al-ok db :compile id))
                  (same literal (al-ok db :show id))
                  (same (.. "{:kind :table\n :keys [\"r\\013\"]\n :children [; \"r\\013\"\n"
                            "            {:kind :str :value " value "}]}")
                        (al-ok db :export id))
                  (same (.. "2 table\n1   1 \"r\\013\": str " value) (al-ok db :tree id)))))]

 ["al set-value quotes a refused value with a tab as \\t"
  #(h.with-db (fn [db]
                (let [id (al-ok db :insert-literal "1")]
                  (has (al-err db :set-value id "1\t2")
                       "invalid value \"1\\t2\" for an `int` node: expected a 64-bit integer such as 5 or -7")
                  (has (al-err db :set-value id "1\r2") "invalid value \"1\\0132\""))))]

 ;; From cli.fnl, with a tab now escaped as \t.
 ["awkward strings round-trip through compile and export, with a tab as \\t"
  #(h.with-db (fn [db]
                (let [value "say \"hi\"\\ \\n\nnext\tline"
                      id (al-ok db :insert-string value)
                      bytes (table.concat [(string.byte value 1 -1)] ",")
                      src (al-ok db :compile id)
                      exported (al-ok db :export id)]
                  (same "\"say \\\"hi\\\"\\\\ \\\\n\\nnext\\tline\"" src)
                  (same bytes (evaluate (.. "(table.concat [(string.byte " src " 1 -1)] \",\")")))
                  (same "{:kind :str :value \"say \\\"hi\\\"\\\\ \\\\n\\nnext\\tline\"}" exported)
                  (same bytes (evaluate (.. "(let [t " exported "] (table.concat [(string.byte t.value 1 -1)] \",\"))"))))))]

 ;; From show.fnl, with a tab now escaped as \t.
 ["al show escapes strings as string->fennel escapes them, with a tab as \\t"
  #(let [shows (fn [source] (same source (show (tree source))))]
     (shows "\"a\\\"b\\\\c\\nd\"")
     (shows "(.. \"a\\\"b\\\\c\\nd\" (tostring 7))")
     (each [_ [text shown] (ipairs [["" "\"\""] ["\r\t\0017\127" "\"\\013\\t\\0017\\127\""]
                                    ["caf\195\169" "\"caf\195\169\""]])]
       (same shown (show {:kind :str :value text}))))]]
