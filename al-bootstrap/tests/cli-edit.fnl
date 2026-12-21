;; `al import`, `al tree`, `al path`, `al parents`, and the edit commands,
;; end to end.
(local h (require :tests.support.harness))
(local {: al : al-ok : al-err : same : has : evaluate : id-ending} h)

(fn insert-factorial [db]
  (let [ok (fn [...] (al-ok db ...))
        n (ok :insert-sym :n)
        two (ok :insert-literal :2)
        small (ok :insert-op "<" n two)
        one (ok :insert-literal :1)
        n-1 (ok :insert-op "-" n one)
        fact (ok :insert-sym :fact)
        rec (ok :insert-call fact n-1)
        product (ok :insert-op "*" n rec)
        body (ok :insert-if small one product)
        f (ok :insert-fn :--name :fact :n :--body body)
        ten (ok :insert-literal :10)
        call (ok :insert-call fact ten)]
    (ok :insert-let (.. "fact=" f) :--body call)))

(fn run [db id] (evaluate (al-ok db :compile id)))

(fn import [db src]
  (h.write (.. db ".import.fnl") src)
  (al-ok db :import (.. db ".import.fnl")))

;; Whether ERR has PATH's lines in a row.
(fn path-follows? [err path]
  (let [ls (h.lines err)]
    (var found false)
    (for [i 1 (- (length ls) (length path) -1)]
      (var all true)
      (each [j want (ipairs path)] (if (not= want (. ls (+ i j -1))) (set all false)))
      (if all (set found true)))
    found))

[["the factorial edited from 10 to 5 gives 120"
  #(h.with-db (fn [db]
                (let [root (insert-factorial db)]
                  (same "3628800" (run db root))
                  (al-ok db :set-value (id-ending (al-ok db :tree root) ": int 10") :5)
                  (same "120" (run db root))
                  (has (al-ok db :export root) "{:kind :int :value 5}"))))]

 ["the factorial edited by replacing the argument gives 120"
  #(h.with-db (fn [db]
                (let [root (insert-factorial db)
                      tree (al-ok db :tree root)
                      ten (id-ending tree ": int 10")
                      call (id-ending tree "body: call")
                      five (al-ok db :insert-literal :5)]
                  (same (.. call " 2") (al-ok db :parents ten))
                  (al-ok db :set-child call :2 five)
                  (same "120" (run db root))
                  ;; Put the 10 back by replacing the 5 wherever it is used.
                  (al-ok db :replace five ten)
                  (same "3628800" (run db root)))))]

 ["tree shows IDs, positions, and binding names"
  #(h.with-db (fn [db]
                (let [root (insert-factorial db)]
                  (same "13 let [fact]
10   1 fact: fn fact [n]
 9     1: if
 3       1: <
 1         1: sym n
 2         2: int 2
 4       2: int 1
 8       3: *
 1         1: sym n
 7         2: call
 6           1: sym fact
 5           2: -
 1             1: sym n
 4             2: int 1
12   2 body: call
 6     1: sym fact
11     2: int 10" (al-ok db :tree root))
                  (same "13 let [fact]\n10   1 fact: fn fact [n] ...\n12   2 body: call ..."
                        (al-ok db :tree root :--depth :1)))))]

 ["export, import, export is identical, from a file or stdin"
  #(h.with-temp-dir
    (fn [dir]
      (let [db (.. dir "/a.db")
            other (.. dir "/b.db")
            exported (. (al db :export (insert-factorial db)) :out)
            file (.. dir "/fact.fnl")]
        (h.write file exported)
        ;; The CLI build shares nodes (the sym n is one entity used three
        ;; times); the export spells each use out, and import makes a node
        ;; for each.
        (same "17" (al-ok other :import file))
        (same exported (. (al other :export :17) :out))
        (same "34" (al-ok other :import :- {:stdin exported}))
        (same exported (. (al other :export :34) :out))
        (same "3628800" (run other "34")))))]

 ["import reports where a file is wrong, and inserts nothing"
  #(h.with-temp-dir
    (fn [dir]
      (let [db (.. dir "/test.db")
            file (.. dir "/bad.fnl")
            missing (.. dir "/missing.fnl")]
        (h.write file "{:kind :list\n :children [{:kind :int :value 1}\n            {:kind :sym :name \"2x\"}]}\n")
        (let [err (al-err db :import file)]
          (has err (.. "couldn't import " file))
          (has err "invalid symbol \"2x\"")
          (assert (path-follows? err ["list" "  2: sym"]) err))
        (same "1" (al-ok db :insert-literal :1))
        (has (al-err db :import missing) (.. "couldn't read " missing)))))]

 ["the edit commands change fields and children"
  #(h.with-db
    (fn [db]
      ;; (let [add (fn [a b] (+ a b)) xs [1 2]] (add (. xs 1) (# xs)))
      (let [root (import db "{:kind :let :names [\"add\" \"xs\"]
                              :children [{:kind :fn :params [\"a\" \"b\"]
                                          :children [{:kind \"+\" :children [{:kind :sym :name \"a\"} {:kind :sym :name \"b\"}]}]}
                                         {:kind :list :children [{:kind :int :value 1} {:kind :int :value 2}]}
                                         {:kind :call
                                          :children [{:kind :sym :name \"add\"}
                                                     {:kind \".\" :children [{:kind :sym :name \"xs\"} {:kind :int :value 1}]}
                                                     {:kind :length :children [{:kind :sym :name \"xs\"}]}]}]}")
            tree (al-ok db :tree root)
            plus (id-ending tree ": +")
            list (id-ending tree "xs: list")
            func (id-ending tree "add: fn [a b]")
            first (id-ending tree "2: .")]
        (same "3" (run db root))
        (al-ok db :set-op plus "*")
        (same "2" (run db root))
        (al-ok db :insert-child list :3 (al-ok db :insert-literal :3))
        (same "3" (run db root))
        (al-ok db :remove-child list :1)
        (same "4" (run db root))
        ;; Rename the parameters and the symbols that use them.
        (al-ok db :set-params func :x :y)
        (each [_ [old new] (ipairs [[:a :x] [:b :y]])]
          (al-ok db :set-name (id-ending (al-ok db :tree root) (.. ": sym " old)) new))
        (same "4" (run db root))
        ;; Bind k to -10 just before the body, and use it as the first argument.
        (let [ten (al-ok db :insert-literal :10)
              k (al-ok db :insert-sym :k)]
          (al-ok db :insert-child root :3 ten :--name :k)
          (al-ok db :set-value ten :-10)
          (al-ok db :replace first k)
          (same "-20" (run db root))
          (al-ok db :set-names root :mul :xs :k)
          (al-ok db :set-name (id-ending (al-ok db :tree root) "1: sym add") :mul)
          (same "-20" (run db root))
          (let [call (h.first-word (al-ok db :parents k))
                pad (fn [id] (.. (string.rep " " (- 2 (length id))) id))]
            (same (.. root " let [mul xs k]\n" (pad func) "   1 mul: fn [x y] ...\n" (pad list)
                      "   2 xs: list ...\n" (pad ten) "   3 k: int -10\n" (pad call) "   4 body: call ...")
                  (al-ok db :tree root :--depth :1))))
        (let [s (al-ok db :insert-string :x)]
          (al-ok db :set-value s "-not a flag")
          (same "{:kind :str :value \"-not a flag\"}" (al-ok db :export s))))))]

 ["edit errors explain what went wrong"
  #(h.with-db (fn [db]
                (let [root (insert-factorial db)]
                  (has (al-err db :set-value :1 :5)
                       "entity 1 is a `sym` node; set-value works on int, bool, and str nodes")
                  (has (al-err db :set-child :3 :3 :2)
                       "entity 3 (a `<` node) has no position 3 for set-child: its children are at positions 1 to 2")
                  (has (al-err db :set-child :3 :1 root) "the tree would contain itself")
                  ;; Without --name, a let's insert-child adds a body expression.
                  (has (al-err db :insert-child root :1 :2)
                       "(a `let` node) has no position 1 for insert-child: use 2 to 3, or give --name to add a binding at 1 to 2")
                  (has (al-err db :replace root :2) "has no parent")
                  (same "3628800" (run db root)))))]

 ["insert-child adds a binding before the first"
  #(h.with-db (fn [db]
                (let [root (insert-factorial db)
                      five (al-ok db :insert-literal :5)
                      base (al-ok db :insert-sym :base)]
                  ;; (let [base 5 fact ...] (fact base))
                  (al-ok db :insert-child root :1 five :--name :base)
                  (al-ok db :replace (id-ending (al-ok db :tree root) "2: int 10") base)
                  (same (.. root " let [base fact]\n" five "   1 base: int 5\n10   2 fact: fn fact [n] ...\n12   3 body: call ...")
                        (al-ok db :tree root :--depth :1))
                  (same "120" (run db root)))))]

 ["help lists the commands"
  #(let [help (al-ok nil :--help)]
     (each [_ command (ipairs [:import :tree :path :parents :set-child :replace :insert-child
                               :remove-child :set-value :set-name :set-op :set-params :set-names
                               :insert-literal])]
       (has help (.. "  " command " "))))]

 ["the path of a nested node feeds set-child"
  #(h.with-db (fn [db]
                (let [root (insert-factorial db)
                      ten (id-ending (al-ok db :tree root) "2: int 10")
                      path (h.lines (al-ok db :path ten))
                      ids (icollect [_ line (ipairs path)] (h.first-word line))
                      five (al-ok db :insert-literal :5)]
                  (same 3 (length path))
                  (same root (. ids 1))
                  (same ten (. ids 3))
                  (assert (: (. path 1) :find "let %[fact%]$"))
                  (assert (: (. path 2) :find "2 body: call$"))
                  (assert (: (. path 3) :find "2: int 10$"))
                  ;; Each line's position, with the ID of the line above, is
                  ;; set-child's PARENT and POSITION.
                  (al-ok db :set-child (. ids 2) (: (. path 3) :match "^%s*%S+%s+(%d+)") five)
                  (same "120" (run db root)))))]

 ["the path of a root is its own line"
  #(h.with-db (fn [db]
                (let [root (insert-factorial db)]
                  (same (.. root " let [fact]") (al-ok db :path root)))))]

 ["the path of a shared node shows every path"
  #(h.with-db (fn [db]
                (let [root (insert-factorial db)
                      ;; The callee `fact` is the same entity inside the function.
                      fact (id-ending (al-ok db :tree root) "6           1: sym fact")
                      path (al-ok db :path fact)]
                  (same 2 (length (h.lines (al-ok db :parents fact))))
                  (has path "path 1 of 2\n")
                  (has path "\n\npath 2 of 2\n")
                  (each [block (string.gmatch (.. path "\n\n") "(.-)\n\n")]
                    (let [ls (h.lines block)]
                      (same root (h.first-word (. ls 2)))
                      (same fact (h.first-word (. ls (length ls))))))
                  (has path "1 fact: fn fact [n]")
                  (has path "2 body: call"))))]

 ["the path of a missing entity fails"
  #(h.with-db (fn [db] (has (al-err db :path :99) "99")))]]
