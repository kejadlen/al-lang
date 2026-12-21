;; Hidden tests for the cli-count task.
(local h (require :tests.support.harness))
(local fennel (require :fennel))
(local outline (require :outline))
(local store (require :store))
(local {: al : al-ok : same : has} h)

(fn stored [text]
  (let [s (store.open ":memory:")]
    (values s (store.insert s (fennel.eval text)))))

(local sample
  "{:kind :do :children [{:kind \"+\" :children [{:kind :int :value 1} {:kind :int :value 2}]}
                         {:kind \".\" :children [{:kind :sym :name :t} {:kind :str :value :k}]}
                         {:kind \"..\" :children [{:kind :str :value :a} {:kind :str :value :b}]}]}")

(local sample-counts "+ 1\n. 1\n.. 1\ndo 1\nint 2\nstr 3\nsym 1")

(fn import [db text] (al-ok db :import "-" {:stdin text}))

[["the outline program counts a loaded tree's kinds in byte order"
  #(let [(s id) (stored sample)]
     (same sample-counts (outline {:count (store.load s id)})))]

 ["a leaf counts only itself"
  #(let [(s id) (stored "{:kind :nil}")]
     (same "nil 1" (outline {:count (store.load s id)})))]

 ["al count prints the counts of a subtree, not the whole program"
  #(h.with-db (fn [db]
                (let [root (import db sample)
                      tree (al-ok db :tree root)
                      concat (h.id-ending tree "3: ..")]
                  (same sample-counts (al-ok db :count root))
                  (same ".. 1\nstr 2" (al-ok db :count concat)))))]

 ["a node in several places counts once for each"
  #(h.with-db (fn [db]
                (let [x (al-ok db :insert-literal :7)
                      xs (al-ok db :insert-list x x)
                      outer (al-ok db :insert-list xs xs x)]
                  (same "int 2\nlist 1" (al-ok db :count xs))
                  (same "int 5\nlist 3" (al-ok db :count outer))
                  (same 8 (length (h.lines (al-ok db :tree outer)))))))]

 ["al count of a missing entity fails as al tree does"
  #(h.with-db (fn [db]
                (al-ok db :insert-nil)
                (let [r (al db :count :99)
                      t (al db :tree :99)]
                  (same 1 r.code)
                  (same "" r.out)
                  (same "error: entity not found: 99\n" r.err)
                  (same t.err r.err))))]

 ["al help lists count in Read the store, after path"
  #(let [help (al-ok nil :help)
         read (help:match "Read the store:\n(.-)\n\n")
         names (icollect [_ line (ipairs (h.lines read))] (h.first-word line))]
     (same [:export :tree :path :count :parents :compile :show] names help))]

 ["al help count describes the command and its argument"
  #(let [help (al-ok nil :help :count)]
     (has help "Usage: al --db <FILE> count <ENTITY_ID>")
     (has help "<ENTITY_ID>  ")
     (same help (al-ok nil :count :--help)))]

 ;; Copied from tests/cli.fnl, with the count raised for `count`.
 ["every command has help and a usage line, count included"
  #(let [help (al-ok nil :--help)
         commands (icollect [_ line (ipairs (h.lines (help:match "^(.-)Other commands:")))]
                    (when (= "  " (line:sub 1 2)) (h.first-word line)))]
     (same 37 (length commands) help)
     (each [_ command (ipairs commands)]
       (each [_ args (ipairs [[:help command] [command :--help]])]
         (has (al-ok nil (table.unpack args)) (.. "Usage: al --db <FILE> " command)
              (table.concat args " ")))))]

 ["al tree and al path are unchanged"
  #(h.with-db (fn [db]
                (let [x (al-ok db :insert-literal :7)
                      xs (al-ok db :insert-list x)]
                  (same (.. xs " list\n" x "   1: int 7") (al-ok db :tree xs))
                  (same (.. xs " list\n" x "   1: int 7") (al-ok db :path x)))))]]
