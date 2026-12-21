;; The Fennel-form node kinds through the CLI: inserting them, export and
;; import, the edit commands, the macro forms that are refused, and programs
;; built from them through `al compile` and `al show`.
(local h (require :tests.support.harness))
(local {: al : al-ok : al-err : same : has : evaluate} h)

;; Builds, with one insert command per Fennel-form kind:
;;
;;   (fn sum [xs]
;;     (var total 0)
;;     (each [_ v (ipairs xs)] (set total (+ total v)))
;;     (for [i 1 3 1] (set (. counts :n) (.. "" i)))
;;     (local t {:kind "sum" :value total})
;;     (let [k (. t :kind)] (do (if (not= k nil) (length xs) (not true)))))
;;
;; and returns the function's ID.
(fn insert-every-kind [db]
  (let [ok (fn [...] (al-ok db ...))
        var-node (ok :insert-var :total (ok :insert-literal :0))
        xs (ok :insert-sym :xs)
        iterate (ok :insert-call (ok :insert-sym :ipairs) xs)
        total (ok :insert-sym :total)
        add (ok :insert-set total (ok :insert-op "+" total (ok :insert-sym :v)))
        each-loop (ok :insert-each :_ :v :--iterator iterate :--body add)
        one (ok :insert-literal :1)
        three (ok :insert-literal :3)
        slot (ok :insert-dot (ok :insert-sym :counts) (ok :insert-string :n))
        text (ok :insert-op ".." (ok :insert-string "") (ok :insert-sym :i))
        count (ok :insert-for :i one three one :--body (ok :insert-set slot text))
        table-node (ok :insert-table (.. "kind=" (ok :insert-string :sum)) (.. "value=" total))
        local-node (ok :insert-local :t table-node)
        read (ok :insert-dot (ok :insert-sym :t) (ok :insert-string :kind))
        present (ok :insert-op "not=" (ok :insert-sym :k) (ok :insert-nil))
        len (ok :insert-op :length xs)
        not-true (ok :insert-op :not (ok :insert-bool :true))
        block (ok :insert-do (ok :insert-if present len not-true))
        let-node (ok :insert-let (.. "k=" read) :--body block)]
    (ok :insert-fn :--name :sum :xs :--body var-node each-loop count local-node let-node)))

;; `al compile ROOT` and `al show ROOT` both evaluate to VALUE.
(fn compiles-and-shows-to [db root value]
  (let [compiled (al-ok db :compile root)
        shown (al-ok db :show root)]
    (same value (evaluate (.. "(tostring " compiled ")")) compiled)
    (same value (evaluate (.. "(tostring " shown ")")) shown)))

(fn line? [text want]
  (accumulate [found false _ line (ipairs (h.lines text))] (or found (= line want))))

[["every Fennel form inserts, exports, and imports back"
  #(h.with-temp-dir
    (fn [dir]
      (let [db (.. dir "/a.db")
            copy (.. dir "/b.db")
            root (insert-every-kind db)
            exported (al-ok db :export root)]
        (each [_ head (ipairs ["{:kind :fn :name \"sum\" :params [\"xs\"] :children ["
                               "{:kind :var :name \"total\" :children ["
                               "{:kind :each :names [\"_\" \"v\"] :children ["
                               "{:kind :set :children [" "{:kind \"+\" :children ["
                               "{:kind :for :name \"i\" :children [" "{:kind \".\" :children ["
                               "{:kind \"..\" :children [" "{:kind :local :name \"t\" :children ["
                               "{:kind :table :keys [\"kind\" \"value\"] :children ["
                               "{:kind :let :names [\"k\"] :children [" "{:kind :do :children ["
                               "{:kind :if :children [" "{:kind \"not=\" :children ["
                               "{:kind :length :children [" "{:kind :not :children ["
                               "{:kind :sym :name \"ipairs\"}" "{:kind :nil}"])]
          (assert (line? exported head) (.. head "\n" exported)))
        (same exported (al-ok copy :export (al-ok copy :import :- {:stdin exported})))
        (has (al-ok db :tree root :--depth :1) (.. root " fn sum [xs]\n")))))]

 ["the insert commands refuse the macro forms"
  #(h.with-db (fn [db]
                (let [one (al-ok db :insert-literal :1)]
                  (each [_ args (ipairs [[:insert-sym :macro] [:insert-sym :import-macros]
                                         [:insert-sym :macros] [:insert-sym :eval-compiler]
                                         [:insert-fn :--name :macro :--body one]
                                         [:insert-fn :import-macros :--body one]
                                         [:insert-let :macros=1 :--body one]
                                         [:insert-local :eval-compiler one] [:insert-var :macro one]
                                         [:insert-each :macro :--iterator one :--body one]
                                         [:insert-for :macros one one one :--body one]])]
                    (has (al-err db (table.unpack args)) "is a Fennel macro form, and Al has no macros"
                         (table.concat args " ")))
                  ;; Nothing was inserted but the literal.
                  (same "2" (al-ok db :insert-nil))
                  ;; Other syntax is refused too, with its own reason.
                  (has (al-err db :insert-sym :when) "`when` is a Fennel special form or built-in macro"))))]

 ["import refuses the macro forms, naming the node"
  #(h.with-db (fn [db]
                (has (al-err db :import :- {:stdin "{:kind :call :children [\n{:kind :sym :name \"import-macros\"}\n{:kind :str :value \"m\"}\n]}"})
                     "`import-macros` is a Fennel macro form, and Al has no macros: a program is the tree in the store, and a macro would run a different program from the one stored")
                (has (al-err db :import :- {:stdin "{:kind :fn :name \"macro\" :params [] :children [{:kind :nil}]}"})
                     "`macro` is a Fennel macro form")
                ;; A failed import leaves the store empty.
                (same "1" (al-ok db :insert-nil))))]

 ["a recursive factorial compiles and shows"
  #(h.with-db (fn [db]
                ;; (let [fact (fn fact [n] (if (= n 0) 1 (* n (fact (- n 1)))))] (fact 10))
                (let [ok (fn [...] (al-ok db ...))
                      n (ok :insert-sym :n)
                      zero (ok :insert-literal :0)
                      one (ok :insert-literal :1)
                      done (ok :insert-op "=" n zero)
                      fact (ok :insert-sym :fact)
                      recur (ok :insert-call fact (ok :insert-op "-" n one))
                      pick (ok :insert-if done one (ok :insert-op "*" n recur))
                      function (ok :insert-fn :--name :fact :n :--body pick)
                      root (ok :insert-let (.. "fact=" function) :--body (ok :insert-call fact (ok :insert-literal :10)))]
                  (same "(let [fact (fn fact [n] (if (= n 0) 1 (* n (fact (- n 1)))))] (fact 10))" (ok :compile root))
                  (compiles-and-shows-to db root "3628800"))))]

 ["a string concat with tostring compiles and shows"
  #(h.with-db (fn [db]
                (let [ok (fn [...] (al-ok db ...))
                      text (ok :insert-call (ok :insert-sym :tostring) (ok :insert-literal :42))]
                  (compiles-and-shows-to db (ok :insert-op ".." (ok :insert-string "n=") text (ok :insert-string "!")) "n=42!"))))]

 ["a key-value table read with . compiles and shows"
  #(h.with-db (fn [db]
                ;; (let [t {:a 1 "two words" 2}] (+ (. t :a) (. t "two words")))
                (let [ok (fn [...] (al-ok db ...))
                      table-node (ok :insert-table (.. "a=" (ok :insert-literal :1)) (.. "two words=" (ok :insert-literal :2)))
                      t (ok :insert-sym :t)
                      sum (ok :insert-op "+" (ok :insert-dot t (ok :insert-string :a)) (ok :insert-dot t (ok :insert-string "two words")))]
                  (compiles-and-shows-to db (ok :insert-let (.. "t=" table-node) :--body sum) "3"))))]

 ["each over ipairs sums a list, and shows"
  #(h.with-db (fn [db]
                ;; (do (var total 0) (each [_ v (ipairs [1 2 3 4])] (set total (+ total v))) total)
                (let [ok (fn [...] (al-ok db ...))
                      var-node (ok :insert-var :total (ok :insert-literal :0))
                      list (ok :insert-list (ok :insert-literal :1) (ok :insert-literal :2) (ok :insert-literal :3) (ok :insert-literal :4))
                      iterate (ok :insert-call (ok :insert-sym :ipairs) list)
                      total (ok :insert-sym :total)
                      add (ok :insert-set total (ok :insert-op "+" total (ok :insert-sym :v)))
                      each-loop (ok :insert-each :_ :v :--iterator iterate :--body add)]
                  (compiles-and-shows-to db (ok :insert-do var-node each-loop total) "10"))))]

 ["set on a var compiles and shows"
  #(h.with-db (fn [db]
                ;; (do (var x 1) (set x (+ x 41)) x)
                (let [ok (fn [...] (al-ok db ...))
                      var-node (ok :insert-var :x (ok :insert-literal :1))
                      x (ok :insert-sym :x)
                      set-node (ok :insert-set x (ok :insert-op "+" x (ok :insert-literal :41)))]
                  (compiles-and-shows-to db (ok :insert-do var-node set-node x) "42"))))]

 ["a multi-branch if compiles with the shared if kind"
  #(h.with-db (fn [db]
                ;; (if false 1 (= 1 2) 2 3) and (if false 1).
                (let [ok (fn [...] (al-ok db ...))
                      no (ok :insert-bool :false)
                      one (ok :insert-literal :1)
                      two (ok :insert-literal :2)
                      chain (ok :insert-if no one (ok :insert-op "=" one two) two (ok :insert-literal :3))
                      short (ok :insert-if no one)
                      src (ok :compile (ok :insert-list chain short))]
                  (same "3\tnil" (evaluate (.. "(let [r " src "] (print (. r 1) (. r 2)))")))
                  (has (al-err db :insert-if no) "2 values required"))))]

 ["the edit commands change Fennel forms in place"
  #(h.with-db
    (fn [db]
      (let [root (insert-every-kind db)
            tree (al-ok db :tree root)
            id-of (fn [suffix]
                    (let [found (icollect [_ line (ipairs (h.lines tree))]
                                  (when (= suffix (line:sub (- (length suffix)))) line))]
                      (assert (. found 1) (.. suffix " in\n" tree))
                      (h.first-word (. found 1))))
            nil-node (al-ok db :insert-nil)]
        ;; Make the function anonymous, then name it again.
        (al-ok db :set-name root)
        (assert (: (al-ok db :export root) :find "{:kind :fn :params [\"xs\"]" 1 true))
        (al-ok db :set-name root :total-of)
        (has (al-err db :set-name root :macro) "Al has no macros")
        ;; Rename the loop's names, a table key, and a symbol.
        (al-ok db :set-names (id-of "each [_ v]") :i :v)
        (al-ok db :set-names (id-of "table") :kind :total)
        (al-ok db :set-name (id-of "sym ipairs") :pairs)
        ;; Add a body expression to the function, and an operand to `..`.
        (al-ok db :insert-child root :6 nil-node)
        (al-ok db :insert-child (id-of ": ..") :3 nil-node)
        (al-ok db :set-op (id-of ": ..") :and)
        (let [exported (al-ok db :export root)]
          (each [_ line (ipairs ["{:kind :fn :name \"total-of\" :params [\"xs\"] :children ["
                                 "{:kind :each :names [\"i\" \"v\"] :children ["
                                 "{:kind :table :keys [\"kind\" \"total\"] :children ["
                                 "{:kind :sym :name \"pairs\"}" "{:kind :and :children ["])]
            (assert (line? exported line) (.. line "\n" exported)))
          (let [tail "]}\n{:kind :nil}\n]}"] (same tail (exported:sub (- (length tail))))))
        ;; A set's target can't become a literal.
        (has (al-err db :set-child (id-of "body: set") :1 nil-node)
             "a :set node assigns to a :sym or a :. node, but its target is a :nil node"))))]]
