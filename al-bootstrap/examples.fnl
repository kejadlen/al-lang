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
  ;; (- (* (+ 1 2) 4) (/ -7 2)) is 12 - -4: / floors.
  :program {:kind :op :op "-"
            :children [{:kind :op :op "*"
                        :children [{:kind :op :op "+"
                                    :children [{:kind :int :value 1}
                                               {:kind :int :value 2}]}
                                   {:kind :int :value 4}]}
                       {:kind :op :op "/"
                        :children [{:kind :int :value -7}
                                   {:kind :int :value 2}]}]}
  :value "16"}
 {:name "division by zero"
  :program {:kind :op :op "/"
            :children [{:kind :int :value 10}
                       {:kind :int :value 0}]}
  :fails "divide by zero"}
 {:name "smallest integer"
  ;; Lua reads -9223372036854775808 as a float.
  :program {:kind :int :value (- -9223372036854775807 1)}
  :value "-9223372036854775808"}
 {:name "smallest integer as an operand"
  ;; (+ -9223372036854775808 1)
  :program {:kind :op :op "+"
            :children [{:kind :int :value (- -9223372036854775807 1)}
                       {:kind :int :value 1}]}
  :value "-9223372036854775807"}
 {:name "largest integer as a string"
  ;; (int->string 9223372036854775807)
  :program {:kind :strop :op "int->string"
            :children [{:kind :int :value 9223372036854775807}]}
  :value "9223372036854775807"}
 {:name "comparisons and if"
  ;; (if (<= 3 4) (if (!= 1 2) (>= 2 2) false) true)
  :program {:kind :if
            :children [{:kind :op :op "<="
                        :children [{:kind :int :value 3}
                                   {:kind :int :value 4}]}
                       {:kind :if
                        :children [{:kind :op :op "!="
                                    :children [{:kind :int :value 1}
                                               {:kind :int :value 2}]}
                                   {:kind :op :op ">="
                                    :children [{:kind :int :value 2}
                                               {:kind :int :value 2}]}
                                   {:kind :bool :value false}]}
                       {:kind :bool :value true}]}
  :value "true"}
 {:name "factorial"
  ;; (let [fact (fn [n] (if (== n 0) 1 (* n (fact (- n 1)))))] (fact 10))
  :program {:kind :let :names ["fact"]
            :children [{:kind :fn :params ["n"]
                        :children [{:kind :if
                                    :children [{:kind :op :op "=="
                                                :children [{:kind :var :name "n"}
                                                           {:kind :int :value 0}]}
                                               {:kind :int :value 1}
                                               {:kind :op :op "*"
                                                :children [{:kind :var :name "n"}
                                                           {:kind :call
                                                            :children [{:kind :var :name "fact"}
                                                                       {:kind :op :op "-"
                                                                        :children [{:kind :var :name "n"}
                                                                                   {:kind :int :value 1}]}]}]}]}]}
                       {:kind :call
                        :children [{:kind :var :name "fact"}
                                   {:kind :int :value 10}]}]}
  :value "3628800"}
 {:name "mutual recursion in tail position"
  ;; (let [even (fn [n] (if (== n 0) true (odd (- n 1))))
  ;;       odd (fn [n] (if (== n 0) false (even (- n 1))))]
  ;;   (even 100001))
  ;; Deep enough to overflow the stack unless the calls are tail calls.
  :program {:kind :let :names ["even" "odd"]
            :children [{:kind :fn :params ["n"]
                        :children [{:kind :if
                                    :children [{:kind :op :op "=="
                                                :children [{:kind :var :name "n"}
                                                           {:kind :int :value 0}]}
                                               {:kind :bool :value true}
                                               {:kind :call
                                                :children [{:kind :var :name "odd"}
                                                           {:kind :op :op "-"
                                                            :children [{:kind :var :name "n"}
                                                                       {:kind :int :value 1}]}]}]}]}
                       {:kind :fn :params ["n"]
                        :children [{:kind :if
                                    :children [{:kind :op :op "=="
                                                :children [{:kind :var :name "n"}
                                                           {:kind :int :value 0}]}
                                               {:kind :bool :value false}
                                               {:kind :call
                                                :children [{:kind :var :name "even"}
                                                           {:kind :op :op "-"
                                                            :children [{:kind :var :name "n"}
                                                                       {:kind :int :value 1}]}]}]}]}
                       {:kind :call
                        :children [{:kind :var :name "even"}
                                   {:kind :int :value 100001}]}]}
  :value "false"}
 {:name "functions as values"
  ;; A function argument, a call on a non-variable callee, a zero-parameter
  ;; function, and two names in one let:
  ;; (let [twice (fn [f x] (f (f x))) seven (fn [] 7)]
  ;;   (twice (fn [y] (* y (seven))) 2))
  :program {:kind :let :names ["twice" "seven"]
            :children [{:kind :fn :params ["f" "x"]
                        :children [{:kind :call
                                    :children [{:kind :var :name "f"}
                                               {:kind :call
                                                :children [{:kind :var :name "f"}
                                                           {:kind :var :name "x"}]}]}]}
                       {:kind :fn :params []
                        :children [{:kind :int :value 7}]}
                       {:kind :call
                        :children [{:kind :var :name "twice"}
                                   {:kind :fn :params ["y"]
                                    :children [{:kind :op :op "*"
                                                :children [{:kind :var :name "y"}
                                                           {:kind :call
                                                            :children [{:kind :var :name "seven"}]}]}]}
                                   {:kind :int :value 2}]}]}
  :value "98"}
 {:name "closures and shadowing"
  ;; (let [x 1 add (fn [a] (fn [x] (+ a x)))] (+ ((add 40) 2) x)) is 42 + 1.
  :program {:kind :let :names ["x" "add"]
            :children [{:kind :int :value 1}
                       {:kind :fn :params ["a"]
                        :children [{:kind :fn :params ["x"]
                                    :children [{:kind :op :op "+"
                                                :children [{:kind :var :name "a"}
                                                           {:kind :var :name "x"}]}]}]}
                       {:kind :op :op "+"
                        :children [{:kind :call
                                    :children [{:kind :call
                                                :children [{:kind :var :name "add"}
                                                           {:kind :int :value 40}]}
                                               {:kind :int :value 2}]}
                                   {:kind :var :name "x"}]}]}
  :value "43"}
 {:name "names that Fennel and Lua use"
  ;; (let [length 3 string 4] (+ length string))
  :program {:kind :let :names ["length" "string"]
            :children [{:kind :int :value 3}
                       {:kind :int :value 4}
                       {:kind :op :op "+"
                        :children [{:kind :var :name "length"}
                                   {:kind :var :name "string"}]}]}
  :value "7"}
 {:name "strings"
  ;; (.. "say \"hi\"\\\n\009" (.. (int->string -42)
  ;;   (string->fennel "a\"b\\c\nd")))
  :program {:kind :strop :op ".."
            :children [{:kind :str :value "say \"hi\"\\\n\009"}
                       {:kind :strop :op ".."
                        :children [{:kind :strop :op "int->string"
                                    :children [{:kind :int :value -42}]}
                                   {:kind :strop :op "string->fennel"
                                    :children [{:kind :str :value "a\"b\\c\nd"}]}]}]}
  :value "say \"hi\"\\\n\t-42\"a\\\"b\\\\c\\nd\""}
 {:name "string escapes"
  ;; (string->fennel "\r\t\0017\127caf\195\169"): control characters as
  ;; three-digit escapes, so a digit after one can't join it.
  :program {:kind :strop :op "string->fennel"
            :children [{:kind :str :value "\r\t\0017\127caf\195\169"}]}
  :value "\"\\013\\009\\0017\\127caf\195\169\""}
 {:name "string equality"
  ;; (== (.. "x" "\ny") "x\ny")
  :program {:kind :op :op "=="
            :children [{:kind :strop :op ".."
                        :children [{:kind :str :value "x"}
                                   {:kind :str :value "\ny"}]}
                       {:kind :str :value "x\ny"}]}
  :value "true"}
 {:name "lists"
  ;; Sums (++ [1 2] [3]) and adds the length of an empty list:
  ;; (let [xs (++ [1 2] [3])
  ;;       sum (fn [i] (if (> i (# xs)) 0 (+ (. xs i) (sum (+ i 1)))))]
  ;;   (+ (sum 1) (# [])))
  :program {:kind :let :names ["xs" "sum"]
            :children [{:kind :concat
                        :children [{:kind :list
                                    :children [{:kind :int :value 1}
                                               {:kind :int :value 2}]}
                                   {:kind :list
                                    :children [{:kind :int :value 3}]}]}
                       {:kind :fn :params ["i"]
                        :children [{:kind :if
                                    :children [{:kind :op :op ">"
                                                :children [{:kind :var :name "i"}
                                                           {:kind :length
                                                            :children [{:kind :var :name "xs"}]}]}
                                               {:kind :int :value 0}
                                               {:kind :op :op "+"
                                                :children [{:kind :index
                                                            :children [{:kind :var :name "xs"}
                                                                       {:kind :var :name "i"}]}
                                                           {:kind :call
                                                            :children [{:kind :var :name "sum"}
                                                                       {:kind :op :op "+"
                                                                        :children [{:kind :var :name "i"}
                                                                                   {:kind :int :value 1}]}]}]}]}]}
                       {:kind :op :op "+"
                        :children [{:kind :call
                                    :children [{:kind :var :name "sum"}
                                               {:kind :int :value 1}]}
                                   {:kind :length
                                    :children [{:kind :list
                                                :children []}]}]}]}
  :value "6"}
 {:name "concat builds a new list"
  ;; (let [a [1 2] b (++ a [3])] (+ (# a) (# b))) is 5, so a is intact.
  :program {:kind :let :names ["a" "b"]
            :children [{:kind :list
                        :children [{:kind :int :value 1}
                                   {:kind :int :value 2}]}
                       {:kind :concat
                        :children [{:kind :var :name "a"}
                                   {:kind :list
                                    :children [{:kind :int :value 3}]}]}
                       {:kind :op :op "+"
                        :children [{:kind :length
                                    :children [{:kind :var :name "a"}]}
                                   {:kind :length
                                    :children [{:kind :var :name "b"}]}]}]}
  :value "5"}
 {:name "fields"
  ;; (fn [t] (.. (. t :kind) (int->string (# (. t :children)))))
  :program {:kind :fn :params ["t"]
            :children [{:kind :strop :op ".."
                        :children [{:kind :field :name "kind"
                                    :children [{:kind :var :name "t"}]}
                                   {:kind :strop :op "int->string"
                                    :children [{:kind :length
                                                :children [{:kind :field :name "children"
                                                            :children [{:kind :var :name "t"}]}]}]}]}]}
  :apply-to {:kind "op" :children [1 2]}
  :value "op2"}
 {:name "unknown kind"
  :program {:kind :bogus}
  :fails "unknown-node-kind"}
 {:name "unknown string operation"
  :program {:kind :strop :op "upcase"
            :children [{:kind :str :value "a"}]}
  :fails "unknown-node-kind"}]
