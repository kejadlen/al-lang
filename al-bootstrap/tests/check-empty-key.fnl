;; Tests of the checker refusing an empty table key.
(local h (require :tests.support.harness))
(local check (require :check))
(local {: same : has} h)

(local message "an empty key: each key in :keys must have at least one character")
(local nil-node {:kind :nil})

[["the checker refuses an empty table key, at the table"
  #(same (.. message "\ntable")
         (check {:kind :table :keys [""] :children [nil-node]}))]
 ["the path leads to a nested table"
  #(same (.. message "\ndo\n  1: table")
         (check {:kind :do :children [{:kind :table :keys ["a" ""] :children [nil-node nil-node]}]}))]
 ["an empty key after a duplicate reports the duplicate"
  #(has (check {:kind :table :keys ["a" "a" ""] :children [nil-node nil-node nil-node]})
        "duplicate key \"a\"")]
 ["an empty key before a duplicate reports the empty key"
  #(has (check {:kind :table :keys ["" "a" "a"] :children [nil-node nil-node nil-node]})
        message)]
 ["a key of one space is still accepted"
  #(same "" (check {:kind :table :keys [" "] :children [nil-node]}))]
 ["an empty name in a let is still an invalid symbol, not an empty key"
  #(let [result (check {:kind :let :names [""] :children [nil-node nil-node]})]
     (assert (not (result:find message 1 true)) result)
     (assert (not= "" result)))]
 ["al import refuses an empty key"
  #(let [db (os.tmpname)
         err (h.al-err db :import "-" {:stdin "{:kind :table :keys [\"\"] :children [{:kind :nil}]}"})]
     (os.remove db)
     (has err message))]
 ["al insert-table refuses an empty key"
  #(let [db (os.tmpname)
         id (h.al-ok db :insert-nil)
         r (h.al db :insert-table (.. "=" id))]
     (os.remove db)
     (assert (not= 0 r.code) "insert-table accepted an empty key")
     (has r.err message))]]
