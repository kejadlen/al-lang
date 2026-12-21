;; The edit program (programs/edit.al.fnl) and the store's node, within?,
;; and update, which the `al` edit commands use. The cases come from the
;; tests of al-lib's edit.rs, which these programs replace. The CLI tests in
;; cli-edit.fnl runs the commands end to end.
(local store (require :store))
(local check (require :check))
(local edit (require :edit))
(local show (require :show))

;; (let [f (fn [x] (+ x 1)) s "a"] (f [1 true] (. s "key") (.. s s)))
(local tree
  {:kind :let :names [:f :s]
   :children [{:kind :fn :params [:x]
               :children [{:kind "+" :children [{:kind :sym :name :x} {:kind :int :value 1}]}]}
              {:kind :str :value "a"}
              {:kind :call
               :children [{:kind :sym :name :f}
                          {:kind :list :children [{:kind :int :value 1} {:kind :bool :value true}]}
                          {:kind "." :children [{:kind :sym :name :s} {:kind :str :value "key"}]}
                          {:kind ".." :children [{:kind :sym :name :s} {:kind :sym :name :s}]}]}]})

;; Entity IDs in the tree, as insert numbers them (children first).
(local ids {:x 1 :one 2 :plus 3 :fn 4 :str 5 :bool 8 :list 9 :dot 12 :cat 15 :call 16 :let 17})

(fn setup []
  (let [s (store.open ":memory:")]
    (assert (= ids.let (store.insert s tree)))
    s))

(fn ref [s id] (. (store.refs s [id]) 1))

;; Runs an edit as the CLI does, raising its error or the checker's.
(fn apply [s id request child]
  (set request.node (store.node s id))
  (if child (set request.child (ref s child)))
  (let [result (edit request)]
    (assert (= nil result.error) result.error)
    (let [unstored {}]
      (each [k v (pairs result.node)] (if (not= k :id) (tset unstored k v)))
      (let [err (check unstored true)] (assert (= "" err) err)))
    (store.update s [result.node])))

(fn refused [s id request child]
  (set request.node (store.node s id))
  (if child (set request.child (ref s child)))
  (let [result (edit request)]
    (or result.error
        (let [unstored {}]
          (each [k v (pairs result.node)] (if (not= k :id) (tset unstored k v)))
          (check unstored true)))))

(fn expect [s id request child needle]
  (let [message (refused s id request child)]
    (assert (message:find needle 1 true) (.. "expected " needle ", got " message))))

(fn shown [s id] (show (store.load s id)))

[["set-child puts a node at any position, and the old one stays"
  #(let [s (setup) five (store.insert s {:kind :int :value 5})]
     (apply s ids.plus {:command :set-child :position 2} five)
     (assert (= "(+ x 5)" (shown s ids.plus)))
     (assert (= 0 (length (store.parents s ids.one))))
     ;; The callee and a let's body are positions too.
     (let [g (store.insert s {:kind :sym :name :g})]
       (apply s ids.call {:command :set-child :position 1} g)
       (assert (= "g" (shown s (. (store.node s ids.call) :children 1 :id))))))]

 ["set-child refuses a position the node lacks"
  #(let [s (setup)]
     (expect s ids.plus {:command :set-child :position 3} ids.one
             "entity 3 (a `+` node) has no position 3 for set-child: its children are at positions 1 to 2")
     (expect s ids.one {:command :set-child :position 1} ids.one
             "entity 2 (an `int` node) has no position 1 for set-child: it has no children"))]

 ["within? finds a node in its own subtree, which an edit would make a cycle"
  #(let [s (setup)]
     (assert (store.within? s ids.let ids.plus))
     (assert (store.within? s ids.plus ids.plus))
     (assert (not (store.within? s ids.plus ids.let))))]

 ["replace swaps every use of a child in a node"
  #(let [s (setup) t (store.insert s {:kind :sym :name :t})]
     (apply s ids.plus {:command :replace :old ids.x} t)
     (assert (= "(+ t 1)" (shown s ids.plus)))
     (let [shared (store.insert s {:kind :list :children [{:id ids.one} {:id ids.one}]})]
       (apply s shared {:command :replace :old ids.one} t)
       (assert (= "[t t]" (shown s shared)))))]

 ["insert-child grows lists, calls, and lets"
  #(let [s (setup)
         zero (store.insert s {:kind :int :value 0})
         nine (store.insert s {:kind :int :value 9})]
     (apply s ids.list {:command :insert-child :position 1} zero)
     (apply s ids.list {:command :insert-child :position 4} nine)
     (assert (= "[0 1 true 9]" (shown s ids.list)))
     (apply s ids.call {:command :insert-child :position 2} zero)
     (assert (= "(f 0 [0 1 true 9] (. s \"key\") (.. s s))" (shown s ids.call)))
     (apply s ids.let {:command :insert-child :position 3 :name :g} nine)
     (apply s ids.let {:command :insert-child :position 1 :name :h} zero)
     (assert (= "h f s g" (table.concat (. (store.node s ids.let) :names) " "))))]

 ["insert-child refuses what wouldn't fit"
  #(let [s (setup)]
     (expect s ids.list {:command :insert-child :position 0} ids.one "use 1 to 3")
     (expect s ids.list {:command :insert-child :position 4} ids.one "use 1 to 3")
     (expect s ids.call {:command :insert-child :position 1} ids.one "use 2 to 5")
     (expect s ids.let {:command :insert-child :position 4 :name :g} ids.one
             "use 1 to 3, or drop --name to add one of the body expressions at 3 to 4")
     (expect s ids.let {:command :insert-child :position 1} ids.one
             "use 3 to 4, or give --name to add a binding at 1 to 3")
     (expect s ids.x {:command :insert-child :position 1} ids.one
             "entity 1 is a `sym` node; insert-child works on list, call")
     (expect s ids.list {:command :insert-child :position 1 :name :a} ids.one
             "whose children have no names; drop --name")
     ;; The checker refuses a bad or repeated name, and a full operator.
     (expect s ids.let {:command :insert-child :position 1 :name :s} ids.one
             "duplicate name s: the names in :names must differ")
     (expect s ids.let {:command :insert-child :position 1 :name :2x} ids.one "invalid symbol \"2x\"")
     (let [n (store.insert s {:kind :not :children [{:kind :bool :value true}]})]
       (expect s n {:command :insert-child :position 2} ids.one
               "a :not node has 1 child (the operand), but this one has 2 children")))]

 ["remove-child shrinks lists, calls, lets, and tables, names and all"
  #(let [s (setup)]
     (apply s ids.list {:command :remove-child :position 1})
     (assert (= "[true]" (shown s ids.list)))
     (apply s ids.call {:command :remove-child :position 4})
     (assert (= "(f [true] (. s \"key\"))" (shown s ids.call)))
     (apply s ids.let {:command :remove-child :position 1})
     (assert (= "s" (table.concat (. (store.node s ids.let) :names) " ")))
     (let [t (store.insert s {:kind :table :keys [:a :b] :children [{:kind :nil} {:kind :nil}]})]
       (apply s t {:command :remove-child :position 1})
       (assert (= "b" (table.concat (. (store.node s t) :keys) " ")))))]

 ["remove-child refuses a position the node lacks, or one its kind needs"
  #(let [s (setup)]
     (expect s ids.call {:command :remove-child :position 1} nil "use 2 to 4")
     (expect s ids.plus {:command :remove-child :position 3} nil "use 1 to 2")
     (let [empty (store.insert s {:kind :list :children []})]
       (expect s empty {:command :remove-child :position 1} nil "it has nothing to remove"))
     (expect s ids.plus {:command :remove-child :position 1} nil
             "a :+ node has at least 2 children (the operands), but this one has 1 children")
     (expect s ids.x {:command :remove-child :position 1} nil "remove-child works on"))]

 ["set-value changes ints, bools, and strings, and refuses what doesn't parse"
  #(let [s (setup)]
     (apply s ids.one {:command :set-value :value "-7"})
     (apply s ids.bool {:command :set-value :value "false"})
     (apply s ids.str {:command :set-value :value "line\nbreak"})
     (assert (= -7 (. (store.node s ids.one) :value)))
     (assert (= false (. (store.node s ids.bool) :value)))
     (assert (= "line\nbreak" (. (store.node s ids.str) :value)))
     (expect s ids.one {:command :set-value :value "1.5"} nil
             "invalid value \"1.5\" for an `int` node: expected a 64-bit integer such as 5 or -7")
     (expect s ids.one {:command :set-value :value "9223372036854775808"} nil "a 64-bit integer")
     (expect s ids.bool {:command :set-value :value "yes"} nil "expected true or false")
     (expect s ids.x {:command :set-value :value "1"} nil
             "entity 1 is a `sym` node; set-value works on int, bool, and str nodes"))]

 ["set-name renames syms and binders, and names or unnames a fn"
  #(let [s (setup)]
     (apply s ids.x {:command :set-name :name "table.insert"})
     (assert (= "table.insert" (. (store.node s ids.x) :name)))
     (apply s ids.fn {:command :set-name :name :inc})
     (assert (= :inc (. (store.node s ids.fn) :name)))
     (apply s ids.fn {:command :set-name})
     (assert (= nil (. (store.node s ids.fn) :name)))
     (expect s ids.fn {:command :set-name :name "a.b"} nil "is a multi-symbol")
     (expect s ids.x {:command :set-name :name :fn} nil "`fn` is a Fennel special form")
     (expect s ids.x {:command :set-name} nil "set-name with no name works on fn nodes")
     (expect s ids.list {:command :set-name :name :y} nil "set-name works on sym, local, var, for, and fn nodes"))]

 ["set-op changes an operator to one that takes as many operands"
  #(let [s (setup)]
     (apply s ids.plus {:command :set-op :op "<="})
     (assert (= "(<= x 1)" (shown s ids.plus)))
     (expect s ids.plus {:command :set-op :op "=="} nil "invalid operator: ==")
     (expect s ids.plus {:command :set-op :op :length} nil "length is a node kind of its own")
     (expect s ids.plus {:command :set-op :op :not} nil
             "a :not node has 1 child (the operand), but this one has 2 children")
     (expect s ids.list {:command :set-op :op "+"} nil "set-op works on Fennel operator nodes"))]

 ["set-params and set-names rename binders, counted where the kind needs"
  #(let [s (setup)]
     (apply s ids.fn {:command :set-params :params [:y :z]})
     (assert (= "y z" (table.concat (. (store.node s ids.fn) :params) " ")))
     (apply s ids.fn {:command :set-params :params []})
     (expect s ids.fn {:command :set-params :params [:y :y]} nil "duplicate name y")
     (apply s ids.let {:command :set-names :names [:g :t]})
     (assert (= "g t" (table.concat (. (store.node s ids.let) :names) " ")))
     (expect s ids.let {:command :set-names :names [:g]} nil
             "entity 17 has 2 bindings, but 1 names were given; to add or remove one, use insert-child or remove-child")
     (let [t (store.insert s {:kind :table :keys [:a] :children [{:kind :nil}]})
           e (store.insert s {:kind :each :names [:k]
                              :children [{:kind :sym :name :xs} {:kind :nil}]})]
       (apply s t {:command :set-names :names ["any text"]})
       (assert (= "any text" (. (store.node s t) :keys 1)))
       (apply s e {:command :set-names :names [:k :v]})
       (assert (= "k v" (table.concat (. (store.node s e) :names) " ")))
       (expect s e {:command :set-names :names []} nil "an :each node needs at least one name"))
     (expect s ids.fn {:command :set-names :names [:a]} nil "set-names works on let, each, and table nodes"))]

 ["a set's target stays a sym or a ."
  #(let [s (setup)
         target (store.insert s {:kind :sym :name :v})
         set-node (store.insert s {:kind :set :children [{:id target} {:id ids.one}]})]
     (apply s set-node {:command :set-child :position 1} ids.dot)
     (expect s set-node {:command :set-child :position 1} ids.one
             "a :set node assigns to a :sym or a :. node, but its target is a :int node")
     ;; The value can be anything.
     (apply s set-node {:command :set-child :position 2} ids.list))]

 ["update rewrites in one transaction, so a failure changes nothing"
  #(let [s (setup)
         plus (store.node s ids.plus)
         list (store.node s ids.list)]
     ;; The list loses its children, then the operators table refuses the kind.
     (set list.children [])
     (set plus.kind "upcase")
     (assert (not (pcall store.update s [list plus])))
     (assert (= "(+ x 1)" (shown s ids.plus)))
     (assert (= "[1 true]" (shown s ids.list))))]]
