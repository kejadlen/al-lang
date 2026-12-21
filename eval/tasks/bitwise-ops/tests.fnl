;; Hidden tests for the bitwise-ops task.
(local h (require :tests.support.harness))
(local check (require :check))
(local seed (require :seed))
(local show (require :show))
(local store (require :store))
(local {: same : has} h)

(fn sym [name] {:kind :sym :name name})
(fn int [value] {:kind :int :value value})
(fn op [kind ...] {:kind kind :children [...]})
(fn str [value] {:kind :str :value value})

;; (.. (band 14 7 13) "," (bor 1 2 8) "," (bxor 5 3) "," (bnot 0) "," (lshift 1 4) "," (rshift 256 4))
(local joined
  (op ".."
      (op :band (int 14) (int 7) (int 13)) (str ",")
      (op :bor (int 1) (int 2) (int 8)) (str ",")
      (op :bxor (int 5) (int 3)) (str ",")
      (op :bnot (int 0)) (str ",")
      (op :lshift (int 1) (int 4)) (str ",")
      (op :rshift (int 256) (int 4))))

(local joined-text
  "(.. (band 14 7 13) \",\" (bor 1 2 8) \",\" (bxor 5 3) \",\" (bnot 0) \",\" (lshift 1 4) \",\" (rshift 256 4))")

(local invalid
  "(expected +, -, *, /, //, %, .., =, not=, <, >, <=, >=, and, or, not, band, bor, bxor, bnot, lshift, or rshift (and length, the length kind))")

[["the compiler compiles the bitwise operators, and they run"
  #(let [compiled (seed joined)]
     (same joined-text compiled)
     (same "4,11,6,-1,16,16" (h.evaluate compiled)))]
 ["the show program shows the bitwise operators as they compile"
  #(same joined-text (show joined))]
 ["the checker accepts each operator with its allowed operand counts"
  #(do (same "" (check joined))
       (same "" (check (op :bxor (int 1) (int 2) (int 3) (int 4))))
       (same "" (check (op :band (sym :a) (sym :b)))))]
 ["the checker refuses a wrong operand count, at the node"
  #(do (same "a :band node has at least 2 children (the operands), but this one has 1 children\ndo\n  1: band"
             (check {:kind :do :children [(op :band (int 1))]}))
       (same "a :lshift node has 2 children (the operands), but this one has 3 children\nlshift"
             (check (op :lshift (int 1) (int 2) (int 3))))
       (same "a :rshift node has 2 children (the operands), but this one has 1 children\nrshift"
             (check (op :rshift (int 1))))
       (same "a :bnot node has 1 child (the operand), but this one has 2 children\nbnot"
             (check (op :bnot (int 1) (int 2))))
       (has (check (op :bor)) "a :bor node has at least 2 children (the operands), but this one has 0 children")
       (has (check (op :bxor (int 1))) "a :bxor node has at least 2 children (the operands), but this one has 1 children"))]
 ["the names stay refused as symbols and call heads, and the other operators are unchanged"
  #(do (has (check (sym :band)) "`band` is a Fennel special form")
       (has (check (op :call (sym :rshift) (int 1) (int 2))) "`rshift` is a Fennel special form")
       (has (check (op "%" (int 1) (int 2) (int 3)))
            "a :% node has 2 children (the operands), but this one has 3 children")
       (same "" (check (op "-" (int 1))))
       (has (check {:kind :float :children []}) "unknown node kind :float"))]
 ["the store keeps the bitwise operators"
  #(let [s (store.open ":memory:")
         id (store.insert s joined)]
     (same joined-text (show (store.load s id))))]
 ["al insert-op builds a bitwise operator that tree, show, and export print"
  #(h.with-db
     (fn [db]
       (let [a (h.al-ok db :insert-literal :12)
             b (h.al-ok db :insert-literal :10)
             n (h.al-ok db :insert-op :band a b)
             exported (h.al-ok db :export n)
             again (h.al-ok db :import "-" {:stdin exported})]
         (same "3 band\n1   1: int 12\n2   2: int 10" (h.al-ok db :tree n))
         (same "(band 12 10)" (h.al-ok db :show n))
         (same "(band 12 10)" (h.al-ok db :show again))
         (same "(bnot 12)" (h.al-ok db :show (h.al-ok db :insert-op :bnot a)))
         (has (h.al-err db :insert-op :lshift a)
              "a :lshift node has 2 children (the operands), but this one has 1 children"))))]
 ["al import refuses a bnot with two operands"
  #(h.with-db
     (fn [db]
       (has (h.al-err db :import "-" {:stdin "{:kind :bnot :children [{:kind :int :value 1} {:kind :int :value 2}]}"})
            "a :bnot node has 1 child (the operand), but this one has 2 children")))]
 ["al set-op changes to and from the bitwise operators"
  #(h.with-db
     (fn [db]
       (let [a (h.al-ok db :insert-literal :256)
             b (h.al-ok db :insert-literal :4)
             n (h.al-ok db :insert-op "+" a b)]
         (h.al-ok db :set-op n :rshift)
         (same "(rshift 256 4)" (h.al-ok db :show n))
         (h.al-ok db :set-op n :bxor)
         (same "(bxor 256 4)" (h.al-ok db :show n))
         (has (h.al-err db :set-op n :bnot)
              "a :bnot node has 1 child (the operand), but this one has 2 children")
         (h.al-ok db :set-op n "*")
         (same "(* 256 4)" (h.al-ok db :show n)))))]
 ["an unknown operator's message lists the bitwise operators"
  #(h.with-db
     (fn [db]
       (let [a (h.al-ok db :insert-literal :1)
             n (h.al-ok db :insert-op "+" a a)]
         (has (h.al-err db :insert-op "==" a a) (.. "invalid operator: == " invalid))
         (has (h.al-err db :set-op n "==") (.. "invalid operator: == " invalid)))))]]
