;; Example Al programs and the values they evaluate to, worked out by hand.
;;
;; `just bootstrap` and `just reseed` compile each one with the compiler they
;; produce, run the result, and fail when a value differs (see "When the
;; seed can't compile the compiler" in bootstrap.sh). The fixed-point check
;; compares the compiler only with itself, so these values are its outside
;; reference: a compiler that miscompiles something and keeps the mistake
;; when it compiles itself passes the fixed-point check, but not these.
;; They catch only what they exercise, so add one for each new compiler
;; feature or edge case.
;;
;; Each example has a :name, a :program in the shape `al export` prints, and
;; either the :value it evaluates to or the text of the error it :fails
;; with. A program whose value is a function is applied to :apply-to first.
;; The value is compared as `tostring` prints it, which tells an integer
;; (16) from a float (16.0) where `=` would not.
[{:name "arithmetic"
  ;; (- (* (+ 1 2) 4) (// -7 2)) is 12 - -4: // floors.
  :program {:kind "-"
            :children [{:kind "*"
                        :children [{:kind "+"
                                    :children [{:kind :int :value 1}
                                               {:kind :int :value 2}]}
                                   {:kind :int :value 4}]}
                       {:kind "//"
                        :children [{:kind :int :value -7}
                                   {:kind :int :value 2}]}]}
  :value "16"}
 {:name "division by zero"
  ;; (// 10 0)
  :program {:kind "//"
            :children [{:kind :int :value 10}
                       {:kind :int :value 0}]}
  :fails "divide by zero"}
 {:name "smallest integer"
  ;; Lua reads -9223372036854775808 as a float.
  :program {:kind :int :value (- -9223372036854775807 1)}
  :value "-9223372036854775808"}
 {:name "smallest integer as an operand"
  ;; (+ -9223372036854775808 1)
  :program {:kind "+"
            :children [{:kind :int :value (- -9223372036854775807 1)}
                       {:kind :int :value 1}]}
  :value "-9223372036854775807"}
 {:name "largest integer as a string"
  ;; (tostring 9223372036854775807)
  :program {:kind :call
            :children [{:kind :sym :name "tostring"}
                       {:kind :int :value 9223372036854775807}]}
  :value "9223372036854775807"}
 {:name "comparisons and if"
  ;; (if (<= 3 4) (if (not= 1 2) (>= 2 2) false) true)
  :program {:kind :if
            :children [{:kind "<="
                        :children [{:kind :int :value 3}
                                   {:kind :int :value 4}]}
                       {:kind :if
                        :children [{:kind "not="
                                    :children [{:kind :int :value 1}
                                               {:kind :int :value 2}]}
                                   {:kind ">="
                                    :children [{:kind :int :value 2}
                                               {:kind :int :value 2}]}
                                   {:kind :bool :value false}]}
                       {:kind :bool :value true}]}
  :value "true"}
 {:name "mutual recursion in tail position"
  ;; (do (var odd nil)
  ;;     (fn even [n] (if (= n 0) true (odd (- n 1))))
  ;;     (set odd (fn [n] (if (= n 0) false (even (- n 1)))))
  ;;     (even 100001))
  ;; Deep enough to overflow the stack unless the calls are tail calls.
  :program {:kind :do
            :children [{:kind :fennel-var :name "odd" :children [{:kind :nil}]}
                       {:kind :fennel-fn :name "even" :params ["n"]
                        :children [{:kind :if
                                    :children [{:kind "="
                                                :children [{:kind :sym :name "n"}
                                                           {:kind :int :value 0}]}
                                               {:kind :bool :value true}
                                               {:kind :call
                                                :children [{:kind :sym :name "odd"}
                                                           {:kind "-"
                                                            :children [{:kind :sym :name "n"}
                                                                       {:kind :int :value 1}]}]}]}]}
                       {:kind :set
                        :children [{:kind :sym :name "odd"}
                                   {:kind :fennel-fn :params ["n"]
                                    :children [{:kind :if
                                                :children [{:kind "="
                                                            :children [{:kind :sym :name "n"}
                                                                       {:kind :int :value 0}]}
                                                           {:kind :bool :value false}
                                                           {:kind :call
                                                            :children [{:kind :sym :name "even"}
                                                                       {:kind "-"
                                                                        :children [{:kind :sym :name "n"}
                                                                                   {:kind :int :value 1}]}]}]}]}]}
                       {:kind :call
                        :children [{:kind :sym :name "even"}
                                   {:kind :int :value 100001}]}]}
  :value "false"}
 {:name "functions as values"
  ;; A function argument, a call on a non-symbol callee, a zero-parameter
  ;; function, and two names in one let:
  ;; (let [twice (fn [f x] (f (f x))) seven (fn [] 7)]
  ;;   (twice (fn [y] (* y (seven))) 2))
  :program {:kind :fennel-let :names ["twice" "seven"]
            :children [{:kind :fennel-fn :params ["f" "x"]
                        :children [{:kind :call
                                    :children [{:kind :sym :name "f"}
                                               {:kind :call
                                                :children [{:kind :sym :name "f"}
                                                           {:kind :sym :name "x"}]}]}]}
                       {:kind :fennel-fn :params []
                        :children [{:kind :int :value 7}]}
                       {:kind :call
                        :children [{:kind :sym :name "twice"}
                                   {:kind :fennel-fn :params ["y"]
                                    :children [{:kind "*"
                                                :children [{:kind :sym :name "y"}
                                                           {:kind :call
                                                            :children [{:kind :sym :name "seven"}]}]}]}
                                   {:kind :int :value 2}]}]}
  :value "98"}
 {:name "closures and shadowing"
  ;; (let [x 1 add (fn [a] (fn [x] (+ a x)))] (+ ((add 40) 2) x)) is 42 + 1.
  :program {:kind :fennel-let :names ["x" "add"]
            :children [{:kind :int :value 1}
                       {:kind :fennel-fn :params ["a"]
                        :children [{:kind :fennel-fn :params ["x"]
                                    :children [{:kind "+"
                                                :children [{:kind :sym :name "a"}
                                                           {:kind :sym :name "x"}]}]}]}
                       {:kind "+"
                        :children [{:kind :call
                                    :children [{:kind :call
                                                :children [{:kind :sym :name "add"}
                                                           {:kind :int :value 40}]}
                                               {:kind :int :value 2}]}
                                   {:kind :sym :name "x"}]}]}
  :value "43"}
 {:name "strings"
  ;; (.. "say \"hi\"\\\n\009" (.. (tostring -42) "a\"b\\c\nd"))
  :program {:kind ".."
            :children [{:kind :str :value "say \"hi\"\\\n\009"}
                       {:kind ".."
                        :children [{:kind :call
                                    :children [{:kind :sym :name "tostring"}
                                               {:kind :int :value -42}]}
                                   {:kind :str :value "a\"b\\c\nd"}]}]}
  :value "say \"hi\"\\\n\t-42a\"b\\c\nd"}
 {:name "string escapes"
  ;; "\r\t\0017\127caf\195\169": the compiled literal spells control
  ;; characters as three-digit escapes, so a digit after one can't join it.
  :program {:kind :str :value "\r\t\0017\127caf\195\169"}
  :value "\r\t\0017\127caf\195\169"}
 {:name "string equality"
  ;; (= (.. "x" "\ny") "x\ny")
  :program {:kind "="
            :children [{:kind ".."
                        :children [{:kind :str :value "x"}
                                   {:kind :str :value "\ny"}]}
                       {:kind :str :value "x\ny"}]}
  :value "true"}
 {:name "lists"
  ;; Sums a list by its indexes and adds the length of an empty list:
  ;; (let [xs [1 2 3]
  ;;       sum (fn sum [i] (if (> i (length xs)) 0 (+ (. xs i) (sum (+ i 1)))))]
  ;;   (+ (sum 1) (length [])))
  :program {:kind :fennel-let :names ["xs" "sum"]
            :children [{:kind :list
                        :children [{:kind :int :value 1}
                                   {:kind :int :value 2}
                                   {:kind :int :value 3}]}
                       {:kind :fennel-fn :name "sum" :params ["i"]
                        :children [{:kind :if
                                    :children [{:kind ">"
                                                :children [{:kind :sym :name "i"}
                                                           {:kind :length
                                                            :children [{:kind :sym :name "xs"}]}]}
                                               {:kind :int :value 0}
                                               {:kind "+"
                                                :children [{:kind "."
                                                            :children [{:kind :sym :name "xs"}
                                                                       {:kind :sym :name "i"}]}
                                                           {:kind :call
                                                            :children [{:kind :sym :name "sum"}
                                                                       {:kind "+"
                                                                        :children [{:kind :sym :name "i"}
                                                                                   {:kind :int :value 1}]}]}]}]}]}
                       {:kind "+"
                        :children [{:kind :call
                                    :children [{:kind :sym :name "sum"}
                                               {:kind :int :value 1}]}
                                   {:kind :length
                                    :children [{:kind :list
                                                :children []}]}]}]}
  :value "6"}
 {:name "fields"
  ;; (fn [t] (.. (. t "kind") (tostring (length (. t "children")))))
  :program {:kind :fennel-fn :params ["t"]
            :children [{:kind ".."
                        :children [{:kind "."
                                    :children [{:kind :sym :name "t"}
                                               {:kind :str :value "kind"}]}
                                   {:kind :call
                                    :children [{:kind :sym :name "tostring"}
                                               {:kind :length
                                                :children [{:kind "."
                                                            :children [{:kind :sym :name "t"}
                                                                       {:kind :str :value "children"}]}]}]}]}]}
  :apply-to {:kind "+" :children [1 2]}
  :value "+2"}
 {:name "recursive factorial"
  ;; (let [fact (fn fact [n] (if (= n 0) 1 (* n (fact (- n 1)))))] (fact 10))
  ;; The fn's own name makes it recursive; let's bindings aren't.
  :program {:kind :fennel-let :names ["fact"]
            :children [{:kind :fennel-fn :name "fact" :params ["n"]
                        :children [{:kind :if
                                    :children [{:kind "=" :children [{:kind :sym :name "n"}
                                                                     {:kind :int :value 0}]}
                                               {:kind :int :value 1}
                                               {:kind "*"
                                                :children [{:kind :sym :name "n"}
                                                           {:kind :call
                                                            :children [{:kind :sym :name "fact"}
                                                                       {:kind "-" :children [{:kind :sym :name "n"}
                                                                                             {:kind :int :value 1}]}]}]}]}]}
                       {:kind :call
                        :children [{:kind :sym :name "fact"}
                                   {:kind :int :value 10}]}]}
  :value "3628800"}
 {:name ".. and tostring"
  ;; (.. "n=" (tostring 42) "!"): tostring is Lua's, reached by name.
  :program {:kind ".."
            :children [{:kind :str :value "n="}
                       {:kind :call
                        :children [{:kind :sym :name "tostring"}
                                   {:kind :int :value 42}]}
                       {:kind :str :value "!"}]}
  :value "n=42!"}
 {:name "a key-value table read with ."
  ;; (let [t {:a 1 "two words" 2}] (+ (. t :a) (. t "two words") (length [])))
  :program {:kind :fennel-let :names ["t"]
            :children [{:kind :table :keys ["a" "two words"]
                        :children [{:kind :int :value 1}
                                   {:kind :int :value 2}]}
                       {:kind "+"
                        :children [{:kind "." :children [{:kind :sym :name "t"}
                                                         {:kind :str :value "a"}]}
                                   {:kind "." :children [{:kind :sym :name "t"}
                                                         {:kind :str :value "two words"}]}
                                   {:kind :length :children [{:kind :table :keys [] :children []}]}]}]}
  :value "3"}
 {:name "each over ipairs sums a list"
  ;; (do (var total 0) (each [_ v (ipairs [1 2 3 4])] (set total (+ total v))) total)
  :program {:kind :do
            :children [{:kind :fennel-var :name "total" :children [{:kind :int :value 0}]}
                       {:kind :each :names ["_" "v"]
                        :children [{:kind :call
                                    :children [{:kind :sym :name "ipairs"}
                                               {:kind :list
                                                :children [{:kind :int :value 1}
                                                           {:kind :int :value 2}
                                                           {:kind :int :value 3}
                                                           {:kind :int :value 4}]}]}
                                   {:kind :set
                                    :children [{:kind :sym :name "total"}
                                               {:kind "+" :children [{:kind :sym :name "total"}
                                                                     {:kind :sym :name "v"}]}]}]}
                       {:kind :sym :name "total"}]}
  :value "10"}
 {:name "set on a var"
  ;; (do (var x 1) (set x (+ x 41)) x)
  :program {:kind :do
            :children [{:kind :fennel-var :name "x" :children [{:kind :int :value 1}]}
                       {:kind :set
                        :children [{:kind :sym :name "x"}
                                   {:kind "+" :children [{:kind :sym :name "x"}
                                                         {:kind :int :value 41}]}]}
                       {:kind :sym :name "x"}]}
  :value "42"}
 {:name "set on fields"
  ;; (let [t {:n 1}] (set (. t :n) 2) (set t.m 3) (+ t.n t.m))
  :program {:kind :fennel-let :names ["t"]
            :children [{:kind :table :keys ["n"] :children [{:kind :int :value 1}]}
                       {:kind :set
                        :children [{:kind "." :children [{:kind :sym :name "t"}
                                                         {:kind :str :value "n"}]}
                                   {:kind :int :value 2}]}
                       {:kind :set
                        :children [{:kind :sym :name "t.m"}
                                   {:kind :int :value 3}]}
                       {:kind "+" :children [{:kind :sym :name "t.n"}
                                             {:kind :sym :name "t.m"}]}]}
  :value "5"}
 {:name "for, local, and a multi-symbol call"
  ;; (do (local t []) (for [i 1 5 2] (table.insert t i)) (.. (length t) (. t 3)))
  ;; i is 1, 3, 5, so t is [1 3 5].
  :program {:kind :do
            :children [{:kind :local :name "t" :children [{:kind :list :children []}]}
                       {:kind :for :name "i"
                        :children [{:kind :int :value 1}
                                   {:kind :int :value 5}
                                   {:kind :int :value 2}
                                   {:kind :call
                                    :children [{:kind :sym :name "table.insert"}
                                               {:kind :sym :name "t"}
                                               {:kind :sym :name "i"}]}]}
                       {:kind ".."
                        :children [{:kind :length :children [{:kind :sym :name "t"}]}
                                   {:kind "." :children [{:kind :sym :name "t"}
                                                         {:kind :int :value 3}]}]}]}
  :value "35"}
 {:name "arithmetic as in Fennel"
  ;; (.. (/ 7 2) " " (// 7 2) " " (% 7 3) " " (- 5)): / is Lua's float
  ;; division, and // floors.
  :program {:kind ".."
            :children [{:kind "/" :children [{:kind :int :value 7} {:kind :int :value 2}]}
                       {:kind :str :value " "}
                       {:kind "//" :children [{:kind :int :value 7} {:kind :int :value 2}]}
                       {:kind :str :value " "}
                       {:kind "%" :children [{:kind :int :value 7} {:kind :int :value 3}]}
                       {:kind :str :value " "}
                       {:kind "-" :children [{:kind :int :value 5}]}]}
  :value "3.5 3 1 -5"}
 {:name "comparisons and logic"
  ;; (and (not= 1 2) (<= 2 2 3) (>= 3 2) (< 1 2) (> 2 1) (or false (not nil)))
  :program {:kind :and
            :children [{:kind "not=" :children [{:kind :int :value 1} {:kind :int :value 2}]}
                       {:kind "<=" :children [{:kind :int :value 2} {:kind :int :value 2}
                                              {:kind :int :value 3}]}
                       {:kind ">=" :children [{:kind :int :value 3} {:kind :int :value 2}]}
                       {:kind "<" :children [{:kind :int :value 1} {:kind :int :value 2}]}
                       {:kind ">" :children [{:kind :int :value 2} {:kind :int :value 1}]}
                       {:kind :or
                        :children [{:kind :bool :value false}
                                   {:kind :not :children [{:kind :nil}]}]}]}
  :value "true"}
 {:name "multi-branch if, if without else, and an anonymous fn"
  ;; (let [sign (fn [x] (if (< x 0) "-" (= x 0) "0" "+"))]
  ;;   (.. (sign -1) (sign 0) (sign 1) (tostring (if false 1))))
  :program {:kind :fennel-let :names ["sign"]
            :children [{:kind :fennel-fn :params ["x"]
                        :children [{:kind :if
                                    :children [{:kind "<" :children [{:kind :sym :name "x"}
                                                                     {:kind :int :value 0}]}
                                               {:kind :str :value "-"}
                                               {:kind "=" :children [{:kind :sym :name "x"}
                                                                     {:kind :int :value 0}]}
                                               {:kind :str :value "0"}
                                               {:kind :str :value "+"}]}]}
                       {:kind ".."
                        :children [{:kind :call :children [{:kind :sym :name "sign"}
                                                           {:kind :int :value -1}]}
                                   {:kind :call :children [{:kind :sym :name "sign"}
                                                           {:kind :int :value 0}]}
                                   {:kind :call :children [{:kind :sym :name "sign"}
                                                           {:kind :int :value 1}]}
                                   {:kind :call
                                    :children [{:kind :sym :name "tostring"}
                                               {:kind :if
                                                :children [{:kind :bool :value false}
                                                           {:kind :int :value 1}]}]}]}]}
  :value "-0+nil"}
 {:name "sequential let and a multi-expression body"
  ;; (let [a 1 b (+ a 1)] (local c (* b 10)) (+ a b c)) is 1 + 2 + 20.
  :program {:kind :fennel-let :names ["a" "b"]
            :children [{:kind :int :value 1}
                       {:kind "+" :children [{:kind :sym :name "a"} {:kind :int :value 1}]}
                       {:kind :local :name "c"
                        :children [{:kind "*" :children [{:kind :sym :name "b"}
                                                         {:kind :int :value 10}]}]}
                       {:kind "+" :children [{:kind :sym :name "a"}
                                             {:kind :sym :name "b"}
                                             {:kind :sym :name "c"}]}]}
  :value "23"}
 {:name "unknown kind"
  :program {:kind :bogus}
  :fails "unknown-node-kind"}]
