;; Hidden tests for the label-in-if task.
(local h (require :tests.support.harness))
(local fennel (require :fennel))
(local check (require :check))
(local outline (require :outline))
(local store (require :store))
(local {: al-ok : al-err : same : has} h)

(fn stored [text]
  (let [s (store.open ":memory:")]
    (values s (store.insert s (fennel.eval text)))))

(fn tree-of [s id ?depth] (outline {:tree (store.load s id) :max-depth ?depth}))
(fn path-of [s id] (outline (store.chains s id)))

(fn int [v] (.. "{:kind :int :value " v "}"))
(fn if-of [n]
  (let [children []]
    (for [i 1 n 1] (table.insert children (int i)))
    (.. "{:kind :if :children [" (table.concat children " ") "]}")))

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

;; docs/tutorial.md's commands, in order, each as {:command :expected}, as
;; cli-tutorial.fnl reads them.
(fn tutorial-steps []
  (let [out []]
    (var in-block false)
    (var current nil)
    (each [_ line (ipairs (h.lines (h.read (.. h.root "/docs/tutorial.md"))))]
      (if (line:find "^```")
          (do (set in-block (not in-block)) (set current nil))
          (and in-block (line:find "^%$ "))
          (do (set current {:command (line:sub 3) :expected []})
              (table.insert out current))
          (and in-block current)
          (table.insert current.expected line)))
    out))

;; The tutorial's tree of the factorial, from before the if's children had
;; roles, and the lines that replace them.
(local relabelled {" 3       1: <=" " 3       1 cond: <="
                   " 4       2: int 1" " 4       2 then: int 1"
                   "11       3: *" "11       3 else: *"})

(fn relabel [command expected]
  (if (= command "al --db edit.db tree 17")
      (icollect [_ line (ipairs expected)] (or (. relabelled line) line))
      expected))

(local empty-do "{:kind :do :children []}")
(local do-message "a :do node has at least 1 child (the body), but this one has 0 children")

[["the tree labels a five-child if by role"
  #(let [(s root) (stored (if-of 5))]
     (same "6 if\n1   1 cond: int 1\n2   2 then: int 2\n3   3 cond: int 3\n4   4 then: int 4\n5   5 else: int 5"
           (tree-of s root)))]

 ["an if with an even number of children has no else"
  #(let [(s root) (stored (if-of 4))]
     (same "5 if\n1   1 cond: int 1\n2   2 then: int 2\n3   3 cond: int 3\n4   4 then: int 4"
           (tree-of s root))
     (let [(s root) (stored (if-of 2))]
       (same "3 if\n1   1 cond: int 1\n2   2 then: int 2" (tree-of s root))))]

 ["the path tells an else from a condition"
  #(let [(s root) (stored (.. "{:kind :do :children [" (if-of 3) " " (if-of 4) "]}"))]
     ;; IDs: 1 to 3 and the first if 4, then 5 to 8 and the second if 9.
     (same 10 root)
     (same "10 do\n 4   1: if\n 3     3 else: int 3" (path-of s 3))
     (same "10 do\n 9   2: if\n 7     3 cond: int 3" (path-of s 7))
     (same "10 do\n 9   2: if\n 8     4 then: int 4" (path-of s 8))
     (same "10 do\n 4   1: if\n 1     1 cond: int 1" (path-of s 1)))]

 ["the checker labels an error path by role"
  #(let [three (.. "{:kind :if :children [" (int 1) " " (int 2) " " empty-do "]}")
         four (.. "{:kind :if :children [" (int 1) " " (int 2) " " (int 3) " " empty-do "]}")
         first (.. "{:kind :if :children [" empty-do " " (int 2) " " (int 3) "]}")]
     (same (.. do-message "\nif\n  3 else: do") (check (fennel.eval three)))
     (same (.. do-message "\nif\n  4 then: do") (check (fennel.eval four)))
     (same (.. do-message "\nif\n  1 cond: do") (check (fennel.eval first))))]

 ["al import names the else in its error path"
  #(let [db (os.tmpname)
         err (al-err db :import "-"
                     {:stdin (.. "{:kind :let :names [\"x\"] :children [" (int 1)
                                 " {:kind :if :children [{:kind :bool :value true} " (int 1)
                                 " {:kind :bool :value false} " (int 2) " " empty-do "]}]}")})]
     (os.remove db)
     (same (.. "error: couldn't import -: " do-message "\nlet [x]\n  2 body: if\n    5 else: do\n") err))]

 ["al tree and al path label the factorial's if"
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
                  (same "13 let [fact]\n10   1 fact: fn fact [n] ...\n12   2 body: call ..."
                        (al-ok db :tree root :--depth :1))
                  (same "13 let [fact]\n10   1 fact: fn fact [n]\n 9     1: if\n 8       3 else: *"
                        (al-ok db :path 8)))))]

 ;; The outline test this task replaces, with the if's labels updated.
 ["outlines every kind with IDs and positions"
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
     (same "22 let [f s]\n 9   1 f: fn [x y] ...\n14   2 s: .. ...\n21   3 body: call ..." (tree-of s root 1))
     (same "22 let [f s] ..." (tree-of s root 0))
     (same "1 sym x" (tree-of s 1 0)))]

 ["the labels of other kinds don't change"
  #(let [(s root) (stored "{:kind :let :names [\"x\"] :children [
{:kind :each :names [\"_\" \"v\"] :children [{:kind :sym :name \"xs\"} {:kind :nil}]}
{:kind :table :keys [\"a\"] :children [{:kind :call :children [{:kind :sym :name \"f\"} {:kind :int :value 1} {:kind :int :value 2}]}]}]}")]
     (same "9 let [x]\n3   1 x: each [_ v]\n1     1 iterator: sym xs\n2     2 body: nil\n8   2 body: table\n7     1 \"a\": call\n4       1: sym f\n5       2: int 1\n6       3: int 2"
           (tree-of s root)))]

 ;; The tutorial test this task replaces, with the if's labels updated.
 ["the tutorial runs as it is written"
  #(h.with-temp-dir
    (fn [dir]
      (let [path (.. h.root "/bin:" (os.getenv "PATH"))
            all (tutorial-steps)]
        (assert (< 50 (length all)) (.. "found " (length all) " commands"))
        (each [_ {: command : expected} (ipairs all)]
          (when (not (or (command:find "^just ") (command:find "al%-bootstrap/")))
            (let [r (h.run [:sh :-c (.. command " 2>&1")] {:cwd dir :env {:PATH path}})]
              (h.same (table.concat (relabel command expected) "\n") (h.chomp r.out) command)))))))]]
