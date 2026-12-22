;; Tests of show and compile taking several IDs.
(local h (require :tests.support.harness))
(local {: al : al-ok : same : has} h)

;; (let [fact (fn fact [n] (if (< n 2) 1 (* n (fact (- n 1)))))] (fact 10)),
;; which fnlfmt lays out on several lines; returns the let's ID.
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

;; Three programs: (+ 1 2), "hi", and the factorial.
(fn insert-three [db]
  (let [sum (al-ok db :insert-op "+" (al-ok db :insert-literal :1) (al-ok db :insert-literal :2))
        text (al-ok db :insert-string "hi")
        fact (insert-factorial db)]
    [sum text fact]))

(fn several [command]
  #(h.with-db
    (fn [db]
      (let [[sum text fact] (insert-three db)
            one (fn [id] (al-ok db command id))
            r (al db command fact sum text fact)]
        (same 0 r.code r.err)
        (same "" r.err)
        (same (.. (table.concat [(one fact) (one sum) (one text) (one fact)] "\n") "\n")
              r.out)))))

;; COMMAND with a missing ID between two that exist.
(fn missing [command]
  #(h.with-db
    (fn [db]
      (let [[sum text] (insert-three db)
            first (al-ok db command sum)
            r (al db command sum :999 text)]
        (same 1 r.code)
        (same "error: entity not found: 999\n" r.err)
        (same (.. first "\n") r.out)))))

[["show prints each ID's program in the order given"
  (several :show)]
 ["compile prints each ID's program in the order given"
  (several :compile)]
 ["show with one ID prints as before"
  #(h.with-db
    (fn [db]
      (let [[sum] (insert-three db)
            r (al db :show sum)]
        (same 0 r.code r.err)
        (same "(+ 1 2)\n" r.out))))]
 ["show fails at a missing ID after printing the IDs before it"
  (missing :show)]
 ["compile fails at a missing ID after printing the IDs before it"
  (missing :compile)]
 ["a missing first ID prints nothing"
  #(h.with-db
    (fn [db]
      (let [[sum] (insert-three db)
            r (al db :compile :999 sum)]
        (same 1 r.code)
        (same "" r.out)
        (has r.err "entity not found: 999"))))]
 ["show and compile with no ID are usage errors"
  #(h.with-db
    (fn [db]
      (each [_ command (ipairs [:show :compile])]
        (let [r (al db command)]
          (same 2 r.code)
          (has r.err "the following required arguments were not provided:\n  <ENTITY_ID>...")
          (has r.err (.. "Usage: al --db <FILE> " command " <ENTITY_ID>..."))))))]
 ["al help show and al help compile describe the IDs"
  #(each [_ command (ipairs [:show :compile])]
     (let [out (al-ok nil :help command)]
       (has out (.. "Usage: al --db <FILE> " command " <ENTITY_ID>...\n"))
       (has out "Arguments:\n  <ENTITY_ID>...  The roots of the programs, printed in this order\n")))]
 ["tree still takes one ID"
  #(h.with-db
    (fn [db]
      (let [[sum text] (insert-three db)
            r (al db :tree sum text)]
        (same 2 r.code)
        (has r.err (.. "unexpected argument '" text "' found")))))]]
