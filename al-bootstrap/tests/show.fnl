;; The show program (programs/show.al.fnl, compiled to show.fnl): the exact
;; text it prints for each node kind, which is the Fennel the kind compiles
;; to, so it evaluates to the same value.
(local h (require :tests.support.harness))
(local tree (require :tests.support.from-fennel))
(local show (require :show))
(local seed (require :seed))
(local {: same : evaluate} h)

;; SOURCE shows as itself.
(fn shows [source] (same source (show (tree source))))

[["literals, operators, and if"
  #(each [_ source (ipairs ["42" "-7" "true" "false" "(+ 1 2)" "(+ (* 2 3) 1)"
                            "(< 1 2)" "(= 1 2)" "(not= 1 2)" "(/ 1 2)" "(// 1 2)"
                            "(if (= 1 2) 42 0)"])]
     (shows source))]

 ["symbols, functions, calls, and lets"
  #(each [_ source (ipairs ["compile-node" "table.insert" "(fn [x y] (+ x y))" "(fn [] 1)"
                            "(fn k [] 1)" "(f 1 true)" "(f)" "(let [a 1 b (fn [] a)] (b))"])]
     (shows source))]

 ["strings, escaped as string->fennel escapes them"
  #(do (shows "\"a\\\"b\\\\c\\nd\"")
       (shows "(.. \"a\\\"b\\\\c\\nd\" (tostring 7))")
       ;; Other control characters get decimal escapes, and non-ASCII
       ;; passes through.
       (each [_ [text shown] (ipairs [["" "\"\""] ["\r\t\0017\127" "\"\\013\\009\\0017\\127\""]
                                      ["caf\195\169" "\"caf\195\169\""]])]
         (same shown (show {:kind :str :value text}))))]

 ["lists, tables, ., and length, which shows as #"
  #(do (each [_ source (ipairs ["[1 2]" "[]" "(. [1 2] 1)" "(# [1 2])" "(. t \"kind\")"])]
         (shows source))
       (same "(fn [] {})" (show {:kind :fn :params [] :children [{:kind :table :keys [] :children []}]}))
       (same "{\"a\\\"b\" 1 \"c\\nd\" 2}"
             (show {:kind :table :keys ["a\"b" "c\nd"] :children [{:kind :int :value 1} {:kind :int :value 2}]})))]

 ["every kind shows as the Fennel it compiles to, but length as #"
  #(let [t (tree "(fn total [xs] (var sum 0) (each [_ v (ipairs xs)] (set sum (+ sum v))) (for [i 1 3 1] (set sum (- sum (% i 2)))) (local t {\"sum\" sum \"a b\" (// 7 2)}) (let [k (. t \"sum\") half (/ 1 2)] (do (set t.k k) nil) (if (not= k nil) (.. \"\" (length xs) \" \" (* k 1) \" \" half \" \" (. t \"a b\") \" \" t.k) (and (or (< 1 2) (> 1 2)) (<= 1 1) (>= 1 1) (= 1 1) (not true)))))")
         shown (show t)]
     (same (pick-values 1 (: (seed t) :gsub "%(length xs%)" "(# xs)")) shown)
     (same "3 4 0.5 3 4" (evaluate (.. "(tostring (" shown " [1 2 3]))"))))]

 ["the smallest integer shows as Fennel reads it"
  #(same "(- -9223372036854775807 1)" (show {:kind :int :value math.mininteger}))]

 ["an unknown kind shows as a marker, and the rest of the tree as usual"
  #(do (same "(unknown-node-kind \"bogus\")" (show {:kind :bogus}))
       (same "[1 (unknown-node-kind \"frob\")]"
             (show {:kind :list :children [{:kind :int :value 1} {:kind :frob}]})))]

 ["every example gives its value when its shown text runs instead"
  ;; run-examples.fnl takes show.fnl as the compiler.
  #(let [dir (.. h.root "/al-bootstrap")
         r (h.run [:fennel (.. dir "/run-examples.fnl") (.. dir "/show.fnl") (.. dir "/examples.fnl")])]
     (assert (= 0 r.code) r.err)
     (h.has r.out "to the right values"))]]
