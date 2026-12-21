;; The store program (programs/store.al.fnl, compiled to store.fnl): what
;; `al export`, `al tree`, `al path`, and `al parents` read. The cli*.fnl
;; tests check what those commands print; these check what only the store
;; sees: the schema and what it refuses, rows no insert command makes, and
;; depth.
(local store (require :store))
(local export (require :export))

(fn temp-db []
  (let [path (os.tmpname)]
    (os.remove path)
    path))

(fn sql [s statement]
  (assert (= 0 (s:exec statement)) (s:errmsg)))

(fn refused [s statement]
  (assert (not= 0 (s:exec statement)) (.. "the store took " statement)))

(fn expect-error [f needle]
  (case (pcall f)
    true (error (.. "expected an error containing " needle))
    (false err) (assert (err:find needle 1 true) err)))

;; Inserts node ID of KIND with the given children.
(fn insert-row [s id kind children]
  (sql s (.. "INSERT INTO nodes (id, kind) VALUES (" id ", '" kind "')"))
  (each [i child (ipairs children)]
    (sql s (.. "INSERT INTO children (parent_id, child_id, position) VALUES ("
               id ", " child ", " (- i 1) ")"))))

[["open creates the schema, and opening again keeps the rows"
  #(let [path (temp-db)
         s (store.open path)]
     (sql s "INSERT INTO nodes (id, kind) VALUES (1, 'nil')")
     (s:close)
     (let [again (store.open path)]
       (assert (= :nil (. (store.load again 1) :kind)))
       (again:close))
     (os.remove path))]

 ["the schema refuses an unknown kind, and a value or name the kind doesn't take"
  #(let [s (store.open ":memory:")]
     (refused s "INSERT INTO nodes (kind) VALUES ('frob')")
     (refused s "INSERT INTO nodes (kind) VALUES ('int')")
     (refused s "INSERT INTO nodes (kind, value) VALUES ('int', '1')")
     (refused s "INSERT INTO nodes (kind, value) VALUES ('int', 1.5)")
     (refused s "INSERT INTO nodes (kind, value) VALUES ('bool', 2)")
     (refused s "INSERT INTO nodes (kind, value) VALUES ('str', 1)")
     (refused s "INSERT INTO nodes (kind, value) VALUES ('nil', 1)")
     (refused s "INSERT INTO nodes (kind) VALUES ('sym')")
     (refused s "INSERT INTO nodes (kind, name) VALUES ('list', 'x')")
     (refused s "INSERT INTO children (parent_id, child_id, position) VALUES (8, 9, 0)")
     (sql s "INSERT INTO nodes (kind, value) VALUES ('str', '')")
     (sql s "INSERT INTO nodes (kind) VALUES ('fn')")
     (sql s "INSERT INTO nodes (kind, name) VALUES ('fn', 'f')"))]

 ["load reads every field a node has"
  #(let [s (store.open ":memory:")]
     (sql s "INSERT INTO nodes (id, kind, value) VALUES (1, 'int', -9223372036854775808), (2, 'bool', 0), (3, 'str', 'a\"b')")
     (sql s "INSERT INTO nodes (id, kind) VALUES (4, 'fn'), (5, 'table')")
     (sql s "INSERT INTO names (node_id, position, name) VALUES (4, 0, 'x'), (5, 0, 'k'), (5, 1, 'b')")
     (sql s "INSERT INTO children (parent_id, child_id, position) VALUES (4, 3, 0), (5, 1, 0), (5, 2, 1)")
     (let [f (store.load s 4)
           t (store.load s 5)]
       (assert (= nil f.name))
       (assert (= :x (. f.params 1)))
       (assert (= "a\"b" (. f.children 1 :value)))
       (assert (= math.mininteger (. t.children 1 :value)))
       (assert (= "integer" (math.type (. t.children 1 :value))))
       (assert (= false (. t.children 2 :value)))
       (assert (= "k b" (table.concat t.keys " ")))
       (assert (= 5 t.id))))]

 ["a missing entity and a malformed node are errors"
  #(let [s (store.open ":memory:")]
     (expect-error #(store.load s 9) "entity not found: 9")
     (expect-error #(store.parents s 9) "entity not found: 9")
     (expect-error #(store.chains s 9) "entity not found: 9")
     (expect-error #(store.refs s [9]) "nonexistent child entity: 9")
     ;; A call with no callee.
     (insert-row s 2 "call" [])
     (expect-error #(store.load s 2)
                   "malformed node: entity 2 has the wrong number of children or names for its kind"))]

 ["a tree deeper than Fennel source can nest loads and exports"
  #(let [s (store.open ":memory:")]
     (insert-row s 1 "nil" [])
     (for [id 2 500] (insert-row s id "list" [(- id 1)]))
     (let [text (export (store.load s 500))]
       ;; Two lines per list, its head and its `]}`, and one for the nil.
       (assert (= 998 (select 2 (text:gsub "\n" "\n"))))))]

 ["parents and chains list every place a node is a child"
  #(let [s (store.open ":memory:")]
     (insert-row s 1 "nil" [])
     (insert-row s 2 "list" [1 1])
     (insert-row s 3 "list" [2])
     (let [parents (store.parents s 1)
           chains (store.chains s 1)]
       (assert (= "2 1, 2 2" (table.concat (icollect [_ [p pos] (ipairs parents)] (.. p " " pos)) ", ")))
       (assert (= 2 (length chains.chains)))
       (assert (= false chains.more))
       ;; Root first: 1 is the second child of 2, which is the first of 3.
       (assert (= 1 (. chains.chains 2 1 :position)))
       (assert (= 2 (. chains.chains 2 2 :position)))
       (assert (= nil (. chains.chains 2 3 :position)))))]

 ["loading a node takes three queries"
  #(let [s (store.open ":memory:")
         id (store.insert s {:kind :let :names [:x] :children [{:kind :int :value 1} {:kind :sym :name :x}]})
         mt (getmetatable s)
         prepare mt.__index.prepare]
     (var queries 0)
     (set mt.__index.prepare (fn [self statement] (set queries (+ queries 1)) (prepare self statement)))
     (store.load s id)
     (set mt.__index.prepare prepare)
     ;; Its row, its children, and its names, for each of the three nodes.
     (assert (= 9 queries) (.. queries " queries")))]]
