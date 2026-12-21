;; Hidden tests for the while-kind task.
(local h (require :tests.support.harness))
(local check (require :check))
(local seed (require :seed))
(local show (require :show))
(local store (require :store))
(local fennel (require :fennel))
(local {: same : has} h)

;; The checker's error for T, as [message path].
(fn rejection [t]
  (let [result (check t)]
    (assert (not= "" result) (.. "expected a rejection of " (fennel.view t)))
    [(result:match "^([^\n]*)\n(.*)$")]))

;; Checks each [tree, part of the message, path].
(fn rejects [cases]
  (each [_ [t needle path] (ipairs cases)]
    (let [[message got] (rejection t)]
      (has message needle (fennel.view t))
      (same path got (.. (fennel.view t) ": " message)))))

(local message "a :while node has at least 2 children (the condition, then the body), but this one has 1 children")

(fn sym [name] {:kind :sym :name name})
(fn int [value] {:kind :int :value value})

;; (do (var i 0) (while (< i 3) (set i (+ i 1)) (set i (* i 1))) i)
(local loop
  {:kind :do
   :children [{:kind :var :name :i :children [(int 0)]}
              {:kind :while
               :children [{:kind "<" :children [(sym :i) (int 3)]}
                          {:kind :set :children [(sym :i) {:kind "+" :children [(sym :i) (int 1)]}]}
                          {:kind :set :children [(sym :i) {:kind "*" :children [(sym :i) (int 1)]}]}]}
              (sym :i)]})

(local loop-text "(do (var i 0) (while (< i 3) (set i (+ i 1)) (set i (* i 1))) i)")

[["the compiler compiles a while, and it loops"
  #(let [compiled (seed loop)]
     (same loop-text compiled)
     (same "3" (h.evaluate compiled)))]
 ["the show program shows a while as it compiles"
  #(same loop-text (show loop))]
 ["the checker accepts a while, and still refuses while as a symbol"
  #(do (same "" (check loop))
       (same "" (check {:kind :while :children [{:kind :bool :value false} {:kind :nil}]}))
       (has (check (sym :while)) "`while` is a Fennel special form")
       (has (check {:kind :call :children [(sym :while) (int 1)]}) "`while` is a Fennel special form"))]
 ["the checker refuses a while with only a condition, at the while"
  #(do (same (.. message "\ndo\n  1: while")
             (check {:kind :do :children [{:kind :while :children [{:kind :bool :value true}]}]}))
       (has (check {:kind :while :children []}) "but this one has 0 children"))]
 ["refuses what isn't a node, and lists while among the kinds"
  #(rejects [[[1 2] "expected a node table such as {:kind :int :value 1}, not a sequence" "?"]
             [{:value 1} "this table has no :kind, so it isn't a node" "?"]
             [{:kind 3} ":kind must be a string such as :int, not an integer" "?"]
             [{:kind :float :value 1} "unknown node kind :float: expected int, bool, str, nil, sym, if, call, list, length, fn, let, do, local, var, set, each, for, while, table, \".\", or a Fennel operator such as \"+\"" "float"]
             [{:kind "==" :children []} "unknown node kind :==" "=="]
             [{:kind :macro :children []} "unknown node kind :macro" "macro"]
             [{:kind :list :children [{:kind :list :children [[1]]}]} "expected a node table" "list\n  1: list\n    1: ?"]])]
 ["every command has help and a usage line"
  #(let [help (h.al-ok nil :--help)
         commands (icollect [_ line (ipairs (h.lines (help:match "^(.-)Other commands:")))]
                    (when (= "  " (line:sub 1 2)) (h.first-word line)))]
     (same 37 (length commands) help)
     (each [_ command (ipairs commands)]
       (each [_ args (ipairs [[:help command] [command :--help]])]
         (has (h.al-ok nil (table.unpack args)) (.. "Usage: al --db <FILE> " command)
              (table.concat args " ")))))]
 ["the store keeps a while"
  #(let [s (store.open ":memory:")
         id (store.insert s loop)]
     (same loop-text (show (store.load s id))))]
 ["al insert-while builds a while that tree, show, and export print"
  #(h.with-db
     (fn [db]
       (let [c (h.al-ok db :insert-literal :1)
             b (h.al-ok db :insert-literal :2)
             w (h.al-ok db :insert-while c b)
             exported (h.al-ok db :export w)
             again (h.al-ok db :import "-" {:stdin exported})]
         (same "3 while\n1   1: int 1\n2   2: int 2" (h.al-ok db :tree w))
         (same "(while 1 2)" (h.al-ok db :show w))
         (same "(while 1 2)" (h.al-ok db :show again))
         (has (h.al-err db :insert-while c) "BODY")
         (has (h.al-ok nil :help :insert-while)
              "Usage: al --db <FILE> insert-while <CONDITION> <BODY>..."))))]
 ["al import refuses a while with only a condition"
  #(h.with-db
     (fn [db]
       (has (h.al-err db :import "-" {:stdin "{:kind :while :children [{:kind :bool :value true}]}"})
            message)))]
 ["insert-child and remove-child edit a while's body"
  #(h.with-db
     (fn [db]
       (let [c (h.al-ok db :insert-literal :1)
             b (h.al-ok db :insert-literal :2)
             w (h.al-ok db :insert-while c b)]
         (h.al-ok db :insert-child w :3 (h.al-ok db :insert-literal :3))
         (h.al-ok db :insert-child w :2 (h.al-ok db :insert-literal :4))
         (same "(while 1 4 2 3)" (h.al-ok db :show w))
         (has (h.al-err db :insert-child w :1 b)
              "(a `while` node) has no position 1 for insert-child: use 2 to 5")
         (h.al-ok db :remove-child w :2)
         (h.al-ok db :remove-child w :3)
         (same "(while 1 2)" (h.al-ok db :show w))
         (has (h.al-err db :remove-child w :2) message)
         (has (h.al-err db :remove-child w :1)
              "(a `while` node) has no position 1 for remove-child: use 2 to 2"))))]]
