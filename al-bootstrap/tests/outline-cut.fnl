;; Tests of tree --depth counting the children it leaves out.
(local h (require :tests.support.harness))
(local fennel (require :fennel))
(local outline (require :outline))
(local store (require :store))
(local {: same : has} h)

(fn stored [text]
  (let [s (store.open ":memory:")]
    (values s (store.insert s (fennel.eval text)))))

(fn tree-of [s id ?depth] (outline {:tree (store.load s id) :max-depth ?depth}))
(fn path-of [s id] (outline (store.chains s id)))

;; Copied from tests/cli-edit.fnl, for the tests restored from it below.
(local {: al-ok : evaluate : id-ending} h)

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

;; IDs: x 1, y 2, + 3, fn 4, int 1 5, list 6, z 7, call 8, let 9.
(local program
  "{:kind :let :names [\"f\" \"xs\"]
    :children [{:kind :fn :params [\"x\" \"y\"]
                :children [{:kind \"+\" :children [{:kind :sym :name \"x\"} {:kind :sym :name \"y\"}]}]}
               {:kind :list :children [{:kind :int :value 1}]}
               {:kind :call :children [{:kind :sym :name \"z\"}]}]}")

[["a cut node counts its direct children"
  #(let [(s root) (stored program)]
     (same "9 let [f xs] ... (3 children)" (tree-of s root 0)))]
 ["one child left out is singular"
  #(let [(s root) (stored program)]
     (same "9 let [f xs]\n4   1 f: fn [x y] ... (1 child)\n6   2 xs: list ... (1 child)\n8   3 body: call ... (1 child)"
           (tree-of s root 1)))]
 ["the count is of direct children, not every node below"
  #(let [(s root) (stored program)]
     (same "4 fn [x y]\n3   1: + ... (2 children)" (tree-of s 4 1)))]
 ["a node that fits within the depth has no count"
  #(let [(s root) (stored program)]
     (same "4 fn [x y]\n3   1: +\n1     1: sym x\n2     2: sym y" (tree-of s 4 2)))]
 ["an empty list at the limit has nothing left out"
  #(let [(s root) (stored "{:kind :do :children [{:kind :list :children []} {:kind :sym :name \"a\"}]}")]
     (same "3 do\n1   1: list\n2   2: sym a" (tree-of s root 1)))]
 ["a tree without a depth is unchanged"
  #(let [(s root) (stored program)]
     (same "9 let [f xs]\n4   1 f: fn [x y]\n3     1: +\n1       1: sym x\n2       2: sym y\n6   2 xs: list\n5     1: int 1\n8   3 body: call\n7     1: sym z"
           (tree-of s root)))]
 ["a path is unchanged"
  #(let [(s root) (stored program)]
     (same "9 let [f xs]\n4   1 f: fn [x y]\n3     1: +\n2       2: sym y" (path-of s 2)))]
 ["al tree --depth prints the counts"
  #(h.with-db
    (fn [db]
      (let [root (h.al-ok db :import :- {:stdin program})]
        (same (.. root " let [f xs]\n4   1 f: fn [x y] ... (1 child)\n6   2 xs: list ... (1 child)\n8   3 body: call ... (1 child)")
              (h.al-ok db :tree root :--depth :1))
        (same (.. root " let [f xs] ... (3 children)") (h.al-ok db :tree root :--depth :0)))))]

 ;; The tests below restore outline.fnl and cli-edit.fnl tests this task
 ;; drops, with only the depth-limited lines updated.
 ["outlines every kind with IDs, positions, and counts"
  #(let [(s root) (stored "{:kind :let :names [\"f\" \"s\"]
                            :children [{:kind :fn :params [\"x\" \"y\"]
                                        :children [{:kind :if
                                                    :children [{:kind \"<\" :children [{:kind :sym :name \"x\"} {:kind :int :value -3}]}
                                                               {:kind :bool :value true}
                                                               {:kind \".\" :children [{:kind :sym :name \"y\"} {:kind :str :value \"kind\"}]}]}]}
                                       {:kind \"..\" :children [{:kind :str :value \"a\\\"\\n\"}
                                                               {:kind :call :children [{:kind :sym :name \"tostring\"} {:kind :int :value 1}]}]}
                                       {:kind :call
                                        :children [{:kind :sym :name \"f\"}
                                                   {:kind :list :children []}
                                                   {:kind \".\" :children [{:kind :length :children [{:kind :list :children []}]}
                                                                          {:kind :list :children []}]}]}]}")]
     (same "22 let [f s]
 9   1 f: fn [x y]
 8     1: if
 3       1 cond: <
 1         1: sym x
 2         2: int -3
 4       2 then: bool true
 7       3 else: .
 5         1: sym y
 6         2: str \"kind\"
14   2 s: ..
10     1: str \"a\\\"\\n\"
13     2: call
11       1: sym tostring
12       2: int 1
21   3 body: call
15     1: sym f
16     2: list
20     3: .
18       1: length
17         1: list
19       2: list" (tree-of s root))
     (same "22 let [f s]\n 9   1 f: fn [x y] ... (1 child)\n14   2 s: .. ... (2 children)\n21   3 body: call ... (3 children)" (tree-of s root 1))
     (same "22 let [f s] ... (3 children)" (tree-of s root 0))
     (same "1 sym x" (tree-of s 1 0)))]

 ["tree shows IDs, positions, binding names, and counts"
  #(h.with-db (fn [db]
                (let [root (insert-factorial db)]
                  (same "13 let [fact]
10   1 fact: fn fact [n]
 9     1: if
 3       1 cond: <
 1         1: sym n
 2         2: int 2
 4       2 then: int 1
 8       3 else: *
 1         1: sym n
 7         2: call
 6           1: sym fact
 5           2: -
 1             1: sym n
 4             2: int 1
12   2 body: call
 6     1: sym fact
11     2: int 10" (al-ok db :tree root))
                  (same "13 let [fact]\n10   1 fact: fn fact [n] ... (1 child)\n12   2 body: call ... (2 children)"
                        (al-ok db :tree root :--depth :1)))))]

 ["the edit commands change fields and children, seen with counts"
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
        (al-ok db :set-params func :x :y)
        (each [_ [old new] (ipairs [[:a :x] [:b :y]])]
          (al-ok db :set-name (id-ending (al-ok db :tree root) (.. ": sym " old)) new))
        (same "4" (run db root))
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
            (same (.. root " let [mul xs k]\n" (pad func) "   1 mul: fn [x y] ... (1 child)\n" (pad list)
                      "   2 xs: list ... (2 children)\n" (pad ten) "   3 k: int -10\n" (pad call) "   4 body: call ... (3 children)")
                  (al-ok db :tree root :--depth :1))))
        (let [s (al-ok db :insert-string :x)]
          (al-ok db :set-value s "-not a flag")
          (same "{:kind :str :value \"-not a flag\"}" (al-ok db :export s))))))]

 ["insert-child adds a binding before the first, seen with counts"
  #(h.with-db (fn [db]
                (let [root (insert-factorial db)
                      five (al-ok db :insert-literal :5)
                      base (al-ok db :insert-sym :base)]
                  (al-ok db :insert-child root :1 five :--name :base)
                  (al-ok db :replace (id-ending (al-ok db :tree root) "2: int 10") base)
                  (same (.. root " let [base fact]\n" five "   1 base: int 5\n10   2 fact: fn fact [n] ... (1 child)\n12   3 body: call ... (2 children)")
                        (al-ok db :tree root :--depth :1))
                  (same "120" (run db root)))))]]
