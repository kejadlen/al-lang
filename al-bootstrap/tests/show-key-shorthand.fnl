;; Tests of show printing table keys in keyword shorthand.
(local h (require :tests.support.harness))
(local tree (require :tests.support.from-fennel))
(local show (require :show))
(local seed (require :seed))
(local {: same : has : evaluate} h)

;; A table node with KEYS and the ints 1 to n as its values.
(fn table-of [keys]
  {:kind :table :keys keys
   :children (icollect [i (ipairs keys)] {:kind :int :value i})})

[["a key that qualifies shows as a keyword"
  #(same "{:kind 1}" (show (table-of ["kind"])))]
 ["the task's example shows as described"
  #(same "{:kind 1 \"a b\" 2 :_x 3 :a-1 4 \"1a\" 5}"
         (show (table-of ["kind" "a b" "_x" "a-1" "1a"])))]
 ["letters, digits, underscores, and hyphens after the first character qualify"
  #(same "{:A 1 :aZ_9-b 2 :_ 3 :x- 4 :true 5 :nil 6 :do 7}"
         (show (table-of ["A" "aZ_9-b" "_" "x-" "true" "nil" "do"])))]
 ["other keys stay quoted"
  #(same "{\"\" 1 \"-a\" 2 \"9\" 3 \"a.b\" 4 \"a?\" 5 \"a:b\" 6 \"caf\195\169\" 7 \"a\\\"b\" 8 \"c\\nd\" 9 \"a\\\\b\" 10}"
         (show (table-of ["" "-a" "9" "a.b" "a?" "a:b" "caf\195\169" "a\"b" "c\nd" "a\\b"])))]
 ["a key with a trailing newline or space stays quoted"
  #(same "{\"kind\\n\" 1 \"kind \" 2}" (show (table-of ["kind\n" "kind "])))]
 ["a str node stays quoted, even when it would qualify as a key"
  #(do (same "(. t \"kind\")" (show (tree "(. t \"kind\")")))
       (same "{:kind \"kind\"}"
             (show {:kind :table :keys ["kind"] :children [{:kind :str :value "kind"}]})))]
 ["the shown text evaluates to the same value as the compiled text"
  #(let [t (tree "(let [t {\"kind\" 1 \"a b\" 2 \"_x\" 3 \"\" 4 \"true\" 5 \"a-1\" 6 \"1a\" 7}] (.. (. t \"kind\") (. t \"a b\") (. t \"_x\") (. t \"\") (. t \"true\") (. t \"a-1\") (. t \"1a\")))")
         shown (show t)]
     (has shown ":kind 1")
     (same "1234567" (evaluate shown) shown)
     (same "1234567" (evaluate (seed t))))]
 ["the compiler still quotes every key"
  #(same "{\"kind\" 1 \"a b\" 2}" (seed (table-of ["kind" "a b"])))]
 ["al show prints the shorthand"
  #(h.with-db (fn [db]
                (let [one (h.al-ok db :insert-literal :1)
                      two (h.al-ok db :insert-literal :2)
                      t (h.al-ok db :insert-table (.. "kind=" one) (.. "a b=" two))]
                  (same "{:kind 1 \"a b\" 2}" (h.al-ok db :show t)))))]]
