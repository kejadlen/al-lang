;; Tests of the compiler leaving out a for step of 1.
(local h (require :tests.support.harness))
(local tree (require :tests.support.from-fennel))
(local seed (require :seed))
(local show (require :show))

;; A function that uses every Fennel-form kind, with a for that counts by one.
(local every-kind-source "(fn total [xs] (var sum 0) (each [_ v (ipairs xs)] (set sum (+ sum v))) (for [i 1 3 1] (set sum (- sum (% i 2)))) (local t {\"sum\" sum \"a b\" (// 7 2)}) (let [k (. t \"sum\") half (/ 1 2)] (do (set t.k k) nil) (if (not= k nil) (.. \"\" (length xs) \" \" (* k 1) \" \" half \" \" (. t \"a b\") \" \" t.k) (and (or (< 1 2) (> 1 2)) (<= 1 1) (>= 1 1) (= 1 1) (not true)))))")
(local {: same : has : evaluate} h)

;; The loops sum i into a var, so the compiled Fennel evaluates to the sum.
(fn summing [loop] (.. "(do (var sum 0) " loop " sum)"))

;; SOURCE compiles to EXPECTED, which evaluates to VALUE.
(fn compiles-to [source expected value]
  (let [compiled (seed (tree source))]
    (same expected compiled source)
    (same value (evaluate compiled) compiled)))

[["every Fennel-form kind compiles to its Fennel form, a step of 1 left out"
  #(let [compiled (seed (tree every-kind-source))]
     (same (pick-values 1 (every-kind-source:gsub "%(for %[i 1 3 1%]" "(for [i 1 3]"))
           compiled)
     ;; sum is 6, less 1 % 2 + 2 % 2 + 3 % 2, so k is 4; (// 7 2) is 3.
     (same "3 4 0.5 3 4" (evaluate (.. "(tostring (" compiled " [1 2 3]))"))))]
 ["every kind shows as the Fennel it compiles to, but length as #, a step of 1 shown, and keys in shorthand"
  #(let [t (tree every-kind-source)
         shown (show t)
         hashed (-> (seed t) (: :gsub "%(length xs%)" "(# xs)") (: :gsub "{\"sum\" sum" "{:sum sum"))
         expected (pick-values 1 (hashed:gsub "%(for %[i 1 3%]" "(for [i 1 3 1]"))]
     (same expected shown)
     (same (-> every-kind-source (: :gsub "%(length xs%)" "(# xs)") (: :gsub "{\"sum\" sum" "{:sum sum")) shown)
     (same "3 4 0.5 3 4" (evaluate (.. "(tostring (" shown " [1 2 3]))"))))]
 ["a step of 1 is left out"
  #(compiles-to (summing "(for [i 1 4 1] (set sum (+ sum i)))")
                (summing "(for [i 1 4] (set sum (+ sum i)))")
                "10")]
 ["a step of 2 is still written"
  #(let [source (summing "(for [i 1 9 2] (set sum (+ sum i)))")]
     (compiles-to source source "25"))]
 ["a step of -1 is still written"
  #(let [source (summing "(for [i 3 1 -1] (set sum (+ (* sum 10) i)))")]
     (compiles-to source source "321"))]
 ["a step that evaluates to 1 is still written"
  #(let [source (summing "(for [i 1 4 (- 2 1)] (set sum (+ sum i)))")]
     (compiles-to source source "10"))]
 ["a symbol bound to 1 is still written"
  #(let [source "(let [one 1] (var sum 0) (for [i 1 4 one] (set sum (+ sum i))) sum)"]
     (compiles-to source source "10"))]
 ["a start or stop of 1 is still written"
  #(compiles-to (summing "(for [i 1 1 1] (set sum (+ sum i)))")
                (summing "(for [i 1 1] (set sum (+ sum i)))")
                "1")]
 ["nested loops each leave out a step of 1"
  #(compiles-to (summing "(for [i 1 3 1] (for [j i 3 1] (set sum (+ sum j))) (set sum (+ sum 100)))")
                (summing "(for [i 1 3] (for [j i 3] (set sum (+ sum j))) (set sum (+ sum 100)))")
                "314")]
 ["al compile leaves out a step of 1, and al show still shows it"
  #(h.with-db
    (fn [db]
      (let [ok (fn [...] (h.al-ok db ...))
            one (ok :insert-literal :1)
            loop (ok :insert-for :i one (ok :insert-literal :3) one
                     :--body (ok :insert-call (ok :insert-sym :print) (ok :insert-sym :i)))]
        (same "(for [i 1 3] (print i))" (ok :compile loop))
        (same "(for [i 1 3 1] (print i))" (ok :show loop)))))]]
