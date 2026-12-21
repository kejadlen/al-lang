;; The compiler, as the seed (seed.fnl): the exact Fennel it emits for each
;; node kind, and what that Fennel evaluates to.
(local h (require :tests.support.harness))
(local tree (require :tests.support.from-fennel))
(local seed (require :seed))
(local {: same : has : evaluate : evaluate-error} h)

;; SOURCE compiles to itself, and evaluates to VALUE.
(fn compiles [source value]
  (let [compiled (seed (tree source))]
    (same source compiled)
    (when value (same value (evaluate compiled) source))))

;; SOURCE's compiled Fennel evaluates to VALUE.
(fn runs [source value] (same value (evaluate (seed (tree source))) source))

;; Strings that need escaping: quotes, backslashes, newlines, other control
;; characters, digits after an escape, and non-ASCII.
(local awkward ["" "plain" "say \"hi\"" "back\\slash \\n \\\"" "line1\nline2\n"
                "\r\t\0017\127" "caf\195\169 \226\156\147"])

(fn bytes [s] (table.concat [(string.byte s 1 -1)] ","))

[["literals"
  #(do (compiles "42" "42")
       (compiles "-7" "-7")
       (compiles "true" "true")
       (compiles "false" "false"))]

 ["arithmetic, with Lua's float and floor division"
  #(do (compiles "(+ 3 4)" "7")
       (compiles "(- 10 3)" "7")
       (compiles "(* 6 7)" "42")
       (compiles "(/ 10 4)" "2.5")
       (compiles "(// 10 3)" "3")
       (runs "(// -7 2)" "-4")
       (compiles "(+ (* 2 3) 1)" "7")
       (has (evaluate-error (seed (tree "(// 10 0)"))) "divide by zero"))]

 ["comparisons"
  #(each [_ [source value] (ipairs [["(= 5 5)" "true"] ["(= 5 3)" "false"] ["(not= 5 3)" "true"]
                                    ["(< 3 5)" "true"] ["(> 5 3)" "true"] ["(<= 5 5)" "true"]
                                    ["(>= 3 5)" "false"]])]
     (compiles source value))]

 ["if takes its branch"
  #(do (compiles "(if true 42 0)" "42")
       (runs "(if false 42 0)" "0")
       (compiles "(if (< 3 5) (+ 10 20) 0)" "30"))]

 ["symbols compile as written, and an unbound one fails in Fennel"
  #(do (compiles "compile-node")
       (compiles "table.insert")
       (has (evaluate-error (seed (tree "nowhere"))) "unknown identifier: nowhere"))]

 ["functions and calls"
  #(do (compiles "(fn [x y] (- x y))")
       (compiles "((fn [x y] (- x y)) 10 3)" "7")
       (compiles "(let [k (fn [] 42)] (k))" "42")
       (runs "((if false (fn [x] x) (fn [x] (* x 2))) 21)" "42"))]

 ["lets bind in order, nest, and shadow"
  #(do (compiles "(let [x (+ 2 3)] (* x x))" "25")
       (runs "(+ 1 (let [x 2] x))" "3")
       (runs "(let [x 1] ((fn [x] x) 2))" "2"))]

 ["recursion through a fn's own name and through a var"
  #(do (runs "(let [fact (fn fact [n] (if (< n 2) 1 (* n (fact (- n 1)))))] (fact 10))" "3628800")
       ;; Deep enough to show the recursive calls are tail calls.
       (runs "(do (var odd nil)
                  (fn even [n] (if (= n 0) true (odd (- n 1))))
                  (set odd (fn [n] (if (= n 0) false (even (- n 1)))))
                  (even 100001))" "false"))]

 ["functions as values and closures"
  #(do (runs "(let [twice (fn [f x] (f (f x))) inc (fn [n] (+ n 1))] (twice inc 5))" "7")
       (runs "(let [add (fn [a] (fn [b] (+ a b)))] ((add 40) 2))" "42"))]

 ["strings round-trip, concatenate, and compare"
  #(do (each [_ s (ipairs awkward)]
         (same (bytes s) (evaluate (.. "(table.concat [(string.byte " (seed {:kind :str :value s}) " 1 -1)] \",\")")) s))
       (same "\"a\\\"b\\\\c\\nd\"" (seed {:kind :str :value "a\"b\\c\nd"}))
       (compiles "(.. (.. \"foo\" \", \") \"bar\")" "foo, bar")
       (runs "(= \"x\\ny\" \"x\\ny\")" "true")
       (runs "(= \"x\\ny\" \"xy\")" "false")
       (runs "(not= \"x\\ny\" \"xy\")" "true")
       ;; Equality is on content, so a concatenation equals its literal.
       (runs "(= (.. \"x\" \"\\ny\") \"x\\ny\")" "true"))]

 ["tostring is Lua's, reached by name"
  #(each [_ [n text] (ipairs [[-42 "-42"] [0 "0"] [math.maxinteger "9223372036854775807"]])]
     (runs (.. "(.. \"n=\" (tostring " n "))") (.. "n=" text)))]

 ["lists, ., and length"
  #(do (compiles "[10 20 30]")
       (compiles "(. [10 20 30] 2)" "20")
       (compiles "(length [10 20 30])" "3")
       (runs "(length [])" "0")
       (let [reader (seed (tree "(fn [t] (. t \"kind\"))"))]
         (same "(fn [t] (. t \"kind\"))" reader)
         (same "int" (evaluate (.. "(" reader " {:kind :int})")))))]

 ["every Fennel-form kind compiles to its Fennel form"
  #(let [source "(fn total [xs] (var sum 0) (each [_ v (ipairs xs)] (set sum (+ sum v))) (for [i 1 3 1] (set sum (- sum (% i 2)))) (local t {\"sum\" sum \"a b\" (// 7 2)}) (let [k (. t \"sum\") half (/ 1 2)] (do (set t.k k) nil) (if (not= k nil) (.. \"\" (length xs) \" \" (* k 1) \" \" half \" \" (. t \"a b\") \" \" t.k) (and (or (< 1 2) (> 1 2)) (<= 1 1) (>= 1 1) (= 1 1) (not true)))))"
         compiled (seed (tree source))]
     (same source compiled)
     ;; sum is 6, less 1 % 2 + 2 % 2 + 3 % 2, so k is 4; (// 7 2) is 3.
     (same "3 4 0.5 3 4" (evaluate (.. "(tostring (" compiled " [1 2 3]))"))))]

 ["an anonymous fn, an empty table, and quoted keys"
  #(do (same "(fn [] {})" (seed {:kind :fn :params [] :children [{:kind :table :keys [] :children []}]}))
       (same "{\"a\\\"b\" 1 \"c\\nd\" 2}"
             (seed {:kind :table :keys ["a\"b" "c\nd"] :children [{:kind :int :value 1} {:kind :int :value 2}]})))]

 ["the smallest integer compiles so Lua reads an integer"
  #(let [compiled (seed {:kind :int :value math.mininteger})]
     (same "(- -9223372036854775807 1)" compiled)
     (same "integer" (evaluate (.. "(math.type " compiled ")"))))]

 ["an unknown kind compiles to a call that fails when loaded"
  #(each [_ [t expected] (ipairs [[{:kind :bogus} "(unknown-node-kind \"bogus\")"]
                                  [{:kind :call :children [{:kind :sym :name "print"} {:kind :frob}]}
                                   "(print (unknown-node-kind \"frob\"))"]])]
     (let [compiled (seed t)]
       (same expected compiled)
       (has (evaluate-error compiled) "unknown-node-kind")))]]
