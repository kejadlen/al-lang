;; Test-only: reads Fennel source, in the forms Al has, as an Al tree, so a
;; test can write the program it means as Fennel instead of building the
;; tree node by node. It reads what `al show` prints: `(# x)` or
;; `(length x)` is the length kind, `(- -9223372036854775807 1)` the
;; smallest int, `[...]` a list, and `{...}` a table. `al import` doesn't
;; read Fennel source, and nothing but the tests uses this.
(local fennel (require :fennel))

(local operators {"+" 1 "-" 1 "*" 1 "/" 1 "//" 1 "%" 1 ".." 1 "=" 1 "not=" 1
                  "<" 1 ">" 1 "<=" 1 ">=" 1 "and" 1 "or" 1 "not" 1})
(local plain {"do" 1 "." 1 "set" 1 "if" 1})

(var convert nil)

(fn convert-all [xs from]
  (fcollect [i (or from 1) (length xs)] (convert (. xs i))))

(fn name-of [s]
  (assert (fennel.sym? s) (.. "expected a symbol: " (fennel.view s)))
  (tostring s))

(fn list-form [x]
  (let [head (. x 1)
        h (or (and (fennel.sym? head) (tostring head)) "")]
    (if (and (= h "-") (= (length x) 3) (= (. x 2) -9223372036854775807) (= (. x 3) 1))
        {:kind :int :value math.mininteger}
        (. operators h) {:kind h :children (convert-all x 2)}
        (or (= h "length") (= h "#")) {:kind :length :children (convert-all x 2)}
        (. plain h) {:kind h :children (convert-all x 2)}
        (= h "fn")
        (let [named (fennel.sym? (. x 2))
              params (if named (. x 3) (. x 2))]
          {:kind :fn :name (if named (tostring (. x 2)) nil)
           :params (icollect [_ p (ipairs params)] (name-of p))
           :children (convert-all x (if named 4 3))})
        (= h "let")
        (let [b (. x 2) names [] children []]
          (for [i 1 (length b) 2]
            (table.insert names (name-of (. b i)))
            (table.insert children (convert (. b (+ i 1)))))
          (each [_ c (ipairs (convert-all x 3))] (table.insert children c))
          {:kind :let : names : children})
        (or (= h "local") (= h "var"))
        {:kind h :name (name-of (. x 2)) :children [(convert (. x 3))]}
        (= h "each")
        (let [b (. x 2) n (length b)]
          {:kind :each :names (fcollect [i 1 (- n 1)] (name-of (. b i)))
           :children [(convert (. b n)) (table.unpack (convert-all x 3))]})
        (= h "for")
        (let [b (. x 2)]
          {:kind :for :name (name-of (. b 1))
           :children [(convert (. b 2)) (convert (. b 3))
                      (if (>= (length b) 4) (convert (. b 4)) {:kind :int :value 1})
                      (table.unpack (convert-all x 3))]})
        {:kind :call :children (convert-all x 1)})))

(set convert
     (fn [x]
       (if (= (type x) "string") {:kind :str :value x}
           (= (type x) "boolean") {:kind :bool :value x}
           (= (type x) "number") (do (assert (= (math.type x) "integer") (.. "not an integer: " x))
                                     {:kind :int :value x})
           (fennel.sym? x) (if (= (tostring x) "nil") {:kind :nil} {:kind :sym :name (tostring x)})
           (fennel.list? x) (list-form x)
           (fennel.sequence? x) {:kind :list :children (convert-all x 1)}
           (fennel.table? x)
           (let [keys (. (getmetatable x) :keys)]
             {:kind :table :keys (icollect [_ k (ipairs keys)] k)
              :children (icollect [_ k (ipairs keys)] (convert (. x k)))})
           (error (.. "can't read as Al: " (fennel.view x))))))

;; The Al tree for the one form in SOURCE.
(fn [source]
  (let [next-form (fennel.parser source)
        (ok form) (next-form)]
    (assert ok (.. "no form in " source))
    (convert form)))
