;; The store's writes (programs/store.al.fnl) and the checker's one-node
;; mode (programs/check.al.fnl), which `al import` and the `al insert-*`
;; commands use. The CLI tests in al-cli/tests check what those commands
;; print; these check what only the store and the checker see.
(local store (require :store))
(local check (require :check))
(local export (require :export))

(fn count [s]
  (var n 0)
  (each [row (s:nrows "SELECT count(*) AS n FROM entities")] (set n row.n))
  n)

(fn expect-error [f needle]
  (case (pcall f)
    true (error (.. "expected an error containing " needle))
    (false err) (assert (err:find needle 1 true) err)))

(local tree
  {:kind :let :names [:x]
   :children [{:kind :int :value math.mininteger}
              {:kind :fn :params [:a] :children [{:kind :sym :name :a}]}]})

[["insert numbers a tree children first, left to right, and load gives it back"
  #(let [s (store.open ":memory:")
         root (store.insert s tree)]
     (assert (= 4 root) root)
     (assert (= 1 (. (store.load s root) :children 1 :id)))
     (assert (= :a (. (store.load s 2) :name)))
     (assert (= (export tree) (export (store.load s root)))))]

 ["a node with an :id is the stored entity, inserted again only by reference"
  #(let [s (store.open ":memory:")
         x (store.insert s {:kind :sym :name :x})
         call (store.insert s {:kind :call :children [{:id x :kind :sym} {:id x :kind :sym}]})]
     (assert (= 2 (count s)))
     (assert (= "(x x)" ((require :show) (store.load s call)))))]

 ["a failed insert leaves the store as it was"
  #(let [s (store.open ":memory:")]
     (store.insert s {:kind :nil})
     ;; The operators table refuses an unknown operator, after the children went in.
     (expect-error #(store.insert s {:kind :upcase :children [{:kind :nil} {:kind :nil}]})
                   "couldn't write the store")
     (assert (= 1 (count s)))
     (assert (= 2 (store.insert s {:kind :nil}))))]

 ["refs gives each entity's kind and refuses a missing one"
  #(let [s (store.open ":memory:")
         x (store.insert s {:kind :str :value ""})
         refs (store.refs s [x x])]
     (assert (= 2 (length refs)))
     (assert (and (= x (. refs 2 :id)) (= :str (. refs 2 :kind))))
     (expect-error #(store.refs s [x 9]) "nonexistent child entity: 9"))]

 ["the one-node checker checks the root and only the kinds of its children"
  #(let [node-only #(check $1 true)]
     (assert (= "" (node-only {:kind :call :children [{:kind :sym :id 1}]})))
     (assert (= "" (node-only {:kind :set :children [{:kind "."} {:kind :int}]})))
     ;; A message alone, with no path.
     (assert (= "duplicate name x: the names in :params must differ"
                (node-only {:kind :fn :params [:x :x] :children [{:kind :nil}]})))
     (assert (= "a :set node assigns to a :sym or a :. node, but its target is a :int node"
                (node-only {:kind :set :children [{:kind :int} {:kind :int}]})))
     ;; The whole-tree checker still refuses a child with no fields.
     (assert (not= "" (check {:kind :call :children [{:kind :sym}]})))
     (assert (= "" (node-only {:kind :call :children [{:kind :sym}]}))))]]
