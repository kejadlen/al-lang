;; The store program (programs/store.al.fnl, compiled to store.fnl): what
;; `al export`, `al tree`, `al path`, and `al parents` read. The CLI tests in
;; al-cli/tests check what those commands print; these check what only the
;; store sees: the schema, rows no insert command makes, and depth.
(local store (require :store))
(local sqlite (require :lsqlite3))
(local export (require :export))

(fn temp-db []
  (let [path (os.tmpname)]
    (os.remove path)
    path))

(fn sql [s statement]
  (assert (= 0 (s:exec statement)) (s:errmsg)))

(fn expect-error [f needle]
  (case (pcall f)
    true (error (.. "expected an error containing " needle))
    (false err) (assert (err:find needle 1 true) err)))

;; Inserts entity `id` as a node of `kind-table` with the given children.
(fn insert-marker [s id kind-table children]
  (sql s (.. "INSERT INTO entities (id) VALUES (" id ")"))
  (sql s (.. "INSERT INTO " kind-table " (entity_id) VALUES (" id ")"))
  (each [i child (ipairs children)]
    (sql s (.. "INSERT INTO children (parent_id, child_id, position) VALUES ("
               id ", " child ", " (- i 1) ")"))))

[["open creates the schema, and opening again keeps the rows"
  #(let [path (temp-db)
         s (store.open path)]
     (sql s "INSERT INTO entities (id) VALUES (1); INSERT INTO nils (entity_id) VALUES (1)")
     (s:close)
     (let [again (store.open path)]
       (assert (= :nil (. (store.load again 1) :kind)))
       (again:close))
     (os.remove path))]

 ["load reads every row a node has"
  #(let [s (store.open ":memory:")]
     (sql s "INSERT INTO entities (id) VALUES (1), (2), (3), (4), (5)")
     (sql s "INSERT INTO literals (entity_id, value) VALUES (1, -9223372036854775808)")
     (sql s "INSERT INTO booleans (entity_id, value) VALUES (2, 0)")
     (sql s "INSERT INTO strings (entity_id, value) VALUES (3, 'a\"b')")
     (sql s "INSERT INTO fns (entity_id, name) VALUES (4, NULL)")
     (sql s "INSERT INTO names (entity_id, position, name) VALUES (4, 0, 'x')")
     (sql s "INSERT INTO kv_tables (entity_id) VALUES (5)")
     (sql s "INSERT INTO names (entity_id, position, name) VALUES (5, 0, 'k'), (5, 1, 'b')")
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

 ["missing entities, empty entities, and malformed nodes are errors"
  #(let [s (store.open ":memory:")]
     (expect-error #(store.load s 9) "entity not found: 9")
     (expect-error #(store.parents s 9) "entity not found: 9")
     (expect-error #(store.chains s 9) "entity not found: 9")
     (sql s "INSERT INTO entities (id) VALUES (1)")
     (expect-error #(store.load s 1) "no component: entity 1 is not any kind of node")
     ;; A call with no callee.
     (insert-marker s 2 "calls" [])
     (expect-error #(store.load s 2)
                   "malformed node: entity 2 has the wrong number of children or names for its kind"))]

 ["a tree deeper than Fennel source can nest loads and exports"
  #(let [s (store.open ":memory:")]
     (sql s "INSERT INTO entities (id) VALUES (1); INSERT INTO nils (entity_id) VALUES (1)")
     (for [id 2 500] (insert-marker s id "lists" [(- id 1)]))
     (let [text (export (store.load s 500))]
       ;; Two lines per list, its head and its `]}`, and one for the nil.
       (assert (= 998 (select 2 (text:gsub "\n" "\n"))))))]

 ["parents and chains list every place a node is a child"
  #(let [s (store.open ":memory:")]
     (sql s "INSERT INTO entities (id) VALUES (1); INSERT INTO nils (entity_id) VALUES (1)")
     (insert-marker s 2 "lists" [1 1])
     (insert-marker s 3 "lists" [2])
     (let [parents (store.parents s 1)
           chains (store.chains s 1)]
       (assert (= "2 1, 2 2" (table.concat (icollect [_ [p pos] (ipairs parents)] (.. p " " pos)) ", ")))
       (assert (= 2 (length chains.chains)))
       (assert (= false chains.more))
       ;; Root first: 1 is the second child of 2, which is the first of 3.
       (assert (= 1 (. chains.chains 2 1 :position)))
       (assert (= 2 (. chains.chains 2 2 :position)))
       (assert (= nil (. chains.chains 2 3 :position)))))]]
