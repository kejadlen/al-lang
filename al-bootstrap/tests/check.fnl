;; The checker (programs/check.al.fnl, compiled to check.fnl): one case per
;; rule, each a tree, what its message says, and the path it names.
(local h (require :tests.support.harness))
(local fennel (require :fennel))
(local check (require :check))
(local {: same : has} h)

(local nil-node {:kind :nil})
(local bad {:kind :sym :name "2x"})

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

[["accepts a valid tree"
  #(each [_ t (ipairs [{:kind :let :names ["a"] :children [{:kind :int :value 1} {:kind :sym :name "a"}]}
                       ;; Fennel reads {} and [] as the same empty table.
                       {:kind :list :children {}}
                       {:kind :int :value math.mininteger}])]
     (same "" (check t) (fennel.view t)))]

 ["refuses what isn't a node"
  #(rejects [[[1 2] "expected a node table such as {:kind :int :value 1}, not a sequence" "?"]
             [{:value 1} "this table has no :kind, so it isn't a node" "?"]
             [{:kind 3} ":kind must be a string such as :int, not an integer" "?"]
             [{:kind :float :value 1} "unknown node kind :float: expected int, bool, str, nil, sym, if, call, list, length, fn, let, do, local, var, set, each, for, while, table, \".\", or a Fennel operator such as \"+\"" "float"]
             [{:kind "==" :children []} "unknown node kind :==" "=="]
             ;; A macro form as a kind is just an unknown kind.
             [{:kind :macro :children []} "unknown node kind :macro" "macro"]
             [{:kind :list :children [{:kind :list :children [[1]]}]} "expected a node table" "list\n  1: list\n    1: ?"]])]

 ["refuses missing, wrong, and unknown fields"
  #(rejects [[{:kind :int} "this :int node needs a :value field" "int"]
             [{:kind :int :value true} "the :value of a :int node must be an integer, not a boolean" "int"]
             [{:kind :int :value 1.5} "the :value of a :int node must be an integer, not a number" "int"]
             [{:kind :bool :value 1} "the :value of a :bool node must be true or false, not an integer" "bool"]
             [{:kind :str :value ["s"]} "the :value of a :str node must be a string, not a sequence" "str"]
             [{:kind :str :value :s :extra 1} "a :str node has no :extra field" "str"]
             ;; The first unknown field in sorted order, since a table has no order.
             [{:kind :str :value :s :zz 1 :aa 2} "a :str node has no :aa field" "str"]
             [{:kind :int :value 1 :children []} "a :int node has no :children field" "int"]
             [{:kind :nil :value 1} "a :nil node has no :value field" "nil"]
             [{:kind :sym} "this :sym node needs a :name field" "sym"]
             [{:kind :sym :name 1} ":name must be a string, not an integer" "sym"]
             [{:kind :if} "this :if node needs a :children field" "if"]
             [{:kind :if :children {:a 1}} ":children must be a sequence, not a table" "if"]
             [{:kind :fn :params "n" :children []} ":params must be a sequence of names such as [\"n\"], not a string" "fn"]
             [{:kind :let :names {"1" "a"} :children []} ":names must be a sequence of names such as [\"n\"], not a table" "let"]
             [{:kind :table :keys :k :children []} ":keys must be a sequence of strings such as [\"n\"], not a string" "table"]
             [{:kind :fn :params [1] :children []} "a name must be a string, not an integer" "fn"]
             [{:kind :fn :params ["n" "n"] :children [{:kind :int :value 1}]} "duplicate name n: the names in :params must differ" "fn"]
             [{:kind :fn :name 3 :params [] :children [nil-node]} ":name must be a string, not an integer" "fn"]
             [{:kind :let :names [] :children [{:kind :int :value 1}]} "a :let node needs at least one name in :names" "let"]
             [{:kind :each :names [] :children [nil-node nil-node]} "an :each node needs at least one name in :names" "each"]
             [{:kind :table :keys ["a" "a"] :children [nil-node nil-node]} "duplicate key \"a\": the keys in :keys must differ" "table"]])]

 ["refuses a child count the kind doesn't allow"
  #(rejects [[{:kind :if :children [nil-node]} "a :if node has at least 2 children (a condition and a branch, more pairs, then an optional else), but this one has 1 children" "if"]
             [{:kind :call :children []} "a :call node has at least 1 child (the callee), but this one has 0 children" "call"]
             [{:kind :length :children [nil-node nil-node]} "a :length node has 1 child (the list), but this one has 2 children" "length"]
             [{:kind :fn :params [] :children []} "a :fn node has at least 1 child (the body)" "fn"]
             [{:kind :do :children []} "a :do node has at least 1 child (the body)" "do"]
             [{:kind :let :names ["a"] :children [nil-node]} "a :let node has at least 2 children (one value per name, then at least one body expression), but this one has 1 children" "let"]
             [{:kind :local :name "x" :children []} "a :local node has 1 child (the value), but this one has 0 children" "local"]
             [{:kind :var :name "x" :children [nil-node nil-node]} "a :var node has 1 child (the value), but this one has 2 children" "var"]
             [{:kind :set :children [nil-node]} "a :set node has 2 children (target, value), but this one has 1 children" "set"]
             [{:kind :each :names ["x"] :children [nil-node]} "at least 2 children (the iterator, then the body)" "each"]
             [{:kind :for :name "i" :children [nil-node nil-node nil-node]} "at least 4 children (start, stop, step, then the body)" "for"]
             [{:kind :table :keys ["a"] :children []} "a :table node has 1 children (one value per key), but this one has 0 children" "table"]
             [{:kind "." :children [nil-node]} "a :. node has at least 2 children (the table, then the keys)" "."]
             [{:kind "%" :children [nil-node]} "a :% node has 2 children (the operands), but this one has 1 children" "%"]
             [{:kind :not :children [nil-node nil-node]} "a :not node has 1 child (the operand), but this one has 2 children" "not"]
             [{:kind "-" :children []} "a :- node has at least 1 child (the operand), but this one has 0 children" "-"]
             [{:kind "+" :children [nil-node]} "a :+ node has at least 2 children (the operands), but this one has 1 children" "+"]])]

 ["refuses a set whose target isn't a place"
  #(rejects [[{:kind :set :children [{:kind :int :value 1} nil-node]} "a :set node assigns to a :sym or a :. node, but its target is a :int node" "set"]])]

 ["refuses symbols Fennel wouldn't read as the name"
  #(rejects [[{:kind :sym :name "if"} "`if` is a Fennel special form or built-in macro, so it can't be a name; where Al supports the form, it is a node kind of its own" "sym"]
             [bad "invalid symbol \"2x\": each field starts with a letter or _ and has letters, digits, and _-!?*+<>=/%, with . between the fields of a multi-symbol (for example `n`, `empty?`, or `table.insert`)" "sym"]
             [{:kind :sym :name "a..b"} "invalid symbol \"a..b\"" "sym"]
             [{:kind :sym :name ""} "invalid symbol \"\"" "sym"]
             [{:kind :sym :name ".."} "`..` is a Fennel special form or built-in macro" "sym"]
             [{:kind :sym :name "nil"} "`nil` is a Fennel literal, so it can't be a name" "sym"]
             [{:kind :sym :name "if.x"} "`if` is a Fennel special form" "sym"]
             [{:kind :local :name "a.b" :children [nil-node]} "\"a.b\" is a multi-symbol, which can name a field but can't be bound; bind a plain symbol such as `x`" "local"]])]

 ["accepts the symbols Fennel reads as names, multi-symbols where they refer"
  #(each [_ name (ipairs ["n" "compile-node" "empty?" "set!" "a->b" "x*" "_" "_G" "tostring"
                          "string.format" "node.children" "a.b-c.d?" "Upper" "a/b%c=d<e>f+" "step2"])]
     (same "" (check {:kind :sym :name name}) name))]

 ["refuses a malformed symbol for its spelling"
  #(each [_ name (ipairs ["" "2x" "-x" "a..b" ".a" "a." "a b" "a:b" "a\"b" "a#" "\195\169" "a$" "a&b"
                          "a~" "@a" "a,b" "a;b" "a'b" "a`b"])]
     (has (. (rejection {:kind :sym :name name}) 1) "invalid symbol" name))]

 ["refuses everything Fennel lists as a special form or macro"
  ;; So a new Fennel can't slip one past the checker's lists.
  #(let [names (icollect [k v (pairs (fennel.syntax))] (when (or v.special? v.macro?) k))]
     (assert (< 50 (length names)) (.. "fennel listed " (length names) " forms"))
     (each [_ name (ipairs names)]
       (let [[message] (rejection {:kind :sym :name name})]
         ;; A name refused only for its spelling must also be one the
         ;; grammar refuses, such as `#` or `?.`.
         (assert (or (not (message:find "^invalid symbol")) (not (name:find "^[A-Za-z_][A-Za-z0-9_!?*+<>=/%%-]*$")))
                 (.. name " is refused only for its spelling")))))]

 ["refuses the macro forms wherever a symbol goes"
  #(do (each [_ [t path] (ipairs [[{:kind :sym :name "macro"} "sym"]
                                  [{:kind :sym :name "macros.x"} "sym"]
                                  [{:kind :call :children [{:kind :sym :name "import-macros"}]} "call\n  1: sym"]
                                  [{:kind :fn :name "eval-compiler" :params [] :children [nil-node]} "fn"]
                                  [{:kind :fn :params ["macros"] :children [nil-node]} "fn"]
                                  [{:kind :let :names ["macro"] :children [nil-node nil-node]} "let"]
                                  [{:kind :local :name "import-macros" :children [nil-node]} "local"]
                                  [{:kind :var :name "eval-compiler" :children [nil-node]} "var"]
                                  [{:kind :each :names ["macro"] :children [nil-node nil-node]} "each"]
                                  [{:kind :for :name "macros" :children [nil-node nil-node nil-node nil-node]} "for"]])]
         (let [[message got] (rejection t)]
           (has message "is a Fennel macro form, and Al has no macros" (fennel.view t))
           (same path got (fennel.view t))))
       (each [_ form (ipairs [:macro :macros :import-macros :require-macros :eval-compiler :macrodebug :quote :unquote])]
         (has (. (rejection {:kind :sym :name form}) 1) (.. "`" form "` is a Fennel macro form")))
       (same 1 (: (. (rejection {:kind :sym :name "macros.x"}) 1) :find "`macros` is a Fennel macro form" 1 true)))]

 ["the path labels each node as al path does"
  #(each [_ [t path] (ipairs [[{:kind :let :names ["a"] :children [bad nil-node]} "let [a]\n  1 a: sym"]
                              [{:kind :let :names ["a"] :children [nil-node bad]} "let [a]\n  2 body: sym"]
                              [{:kind :table :keys ["k\"ey"] :children [bad]} "table\n  1 \"k\\\"ey\": sym"]
                              [{:kind :each :names ["k" "v"] :children [bad nil-node]} "each [k v]\n  1 iterator: sym"]
                              [{:kind :each :names ["x"] :children [nil-node bad]} "each [x]\n  2 body: sym"]
                              [{:kind :for :name "i" :children [nil-node nil-node bad nil-node]} "for i\n  3 step: sym"]
                              [{:kind :for :name "i" :children [nil-node nil-node nil-node bad]} "for i\n  4 body: sym"]
                              [{:kind :set :children [{:kind :sym :name "a"} bad]} "set\n  2 value: sym"]
                              [{:kind :fn :name "f" :params ["x" "y"] :children [bad]} "fn f [x y]\n  1: sym"]
                              [{:kind :fn :params ["x"] :children [bad]} "fn [x]\n  1: sym"]
                              [{:kind :do :children [{:kind :var :name "v" :children [{:kind :call :children [{:kind :sym :name "f"} bad]}]}]}
                               "do\n  1: var v\n    1: call\n      2: sym"]])]
     (let [[message got] (rejection t)]
       (assert (message:find "^invalid symbol \"2x\"") message)
       (same path got (fennel.view t))))]

 ["reports the first error: a node's fields before its children, children in order"
  #(do (same ["a :list node has no :extra field" "list"]
             (rejection {:kind :list :extra 1 :children [bad {:kind :int}]}))
       (same ["this :int node needs a :value field" "list\n  1: int"]
             (rejection {:kind :list :children [{:kind :int} bad]})))]]
