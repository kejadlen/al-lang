;; The export program (programs/export.al.fnl, compiled to export.fnl): the
;; layout `al export` writes, and that Fennel reads it back as the tree.
(local h (require :tests.support.harness))
(local fennel (require :fennel))
(local export (require :export))
(local check (require :check))
(local outline (require :outline))
(local store (require :store))
(local {: same : has} h)

;; TEXT read back by Fennel.
(fn back [text] (fennel.eval text))

(fn int [v] {:kind :int :value v})

[["leaves, on one line each"
  #(do (same "{:kind :int :value -7}" (export (int -7)))
       (same "{:kind :bool :value true}" (export {:kind :bool :value true}))
       (same "{:kind :bool :value false}" (export {:kind :bool :value false}))
       (same false (. (back (export {:kind :bool :value false})) :value))
       (same "{:kind :sym :name \"compile-node\"}" (export {:kind :sym :name "compile-node"}))
       (same "{:kind :nil}" (export {:kind :nil}))
       (same nil (. (back (export (int -7))) :children)))]

 ["fns and calls"
  #(do (same "{:kind :fn :params [\"x\" \"y\"] :children [\n{:kind :sym :name \"y\"}\n]}"
             (export {:kind :fn :params [:x :y] :children [{:kind :sym :name :y}]}))
       (has (export {:kind :fn :name :f :params [] :children [(int 1)]})
            "{:kind :fn :name \"f\" :params [] :children [\n")
       (same 0 (length (. (back (export {:kind :fn :name :f :params [] :children [(int 1)]})) :params)))
       (same "{:kind :call :children [\n{:kind :sym :name \"f\"}\n{:kind :int :value 1}\n{:kind :int :value 2}\n]}"
             (export {:kind :call :children [{:kind :sym :name :f} (int 1) (int 2)]})))]

 ["a let labels each value with its name, and the body with in"
  #(let [text (export {:kind :let :names [:a :b] :children [(int 1) (int 2) {:kind :sym :name :a}]})
         t (back text)]
     (same "{:kind :let :names [\"a\" \"b\"] :children [\n; a\n{:kind :int :value 1}\n; b\n{:kind :int :value 2}\n; in\n{:kind :sym :name \"a\"}\n]}" text)
     ;; Value i pairs with name i; the body follows the last value.
     (same "a1b2sym" (.. (. t.names 1) (. t.children 1 :value) (. t.names 2) (. t.children 2 :value)
                         (. t.children (+ 1 (length t.names)) :kind))))]

 ["the smallest integer is written so Lua reads an integer"
  #(let [text (export (int math.mininteger))]
     (same "{:kind :int :value (- -9223372036854775807 1)}" text)
     (same "integer" (math.type (. (back text) :value))))]

 ["strings round-trip, byte for byte"
  #(do (each [_ s (ipairs ["" "plain" "say \"hi\"" "a\\b" "l1\nl2" "\r\t\0017" "caf\195\169"])]
         (let [text (export {:kind :str :value s})]
           (has text "{:kind :str :value \"")
           (same s (. (back text) :value))))
       (same "{:kind :str :value \"a\\\"b\\\\c\\nd\"}" (export {:kind :str :value "a\"b\\c\nd"})))]

 ["lists, ., and length"
  #(let [list {:kind :list :children [(int 1) (int 2)]}]
     (same "{:kind :list :children [\n{:kind :int :value 1}\n{:kind :int :value 2}\n]}" (export list))
     (same "{:kind :list :children []}" (export {:kind :list :children []}))
     (same "list0" (let [t (back (export {:kind :list :children []}))] (.. t.kind (length t.children))))
     (let [t (back (export {:kind "." :children [list (int 1)]}))]
       (same ".list1" (.. t.kind (. t.children 1 :kind) (. t.children 2 :value))))
     (let [t (back (export {:kind :length :children [list]}))]
       (same "length1" (.. t.kind (length t.children)))))]

 ["the programs handle a tree deeper than Fennel source can nest"
  #(let [levels 1000
         t (accumulate [node (int 1) _ (ipairs (fcollect [i 1 levels] i))] {:kind :list :children [node]})
         text (export t)
         s (store.open ":memory:")]
     (same "" (check t))
     (same (.. "{:kind :int :value 1}" (string.rep "\n]}" levels)) (text:sub (- (+ 21 (* 3 levels)))))
     (same (+ levels 1) (length (h.lines (outline {:tree (store.load s (store.insert s t))})))))]

 ["export, insert, load, and export again gives the same text for every kind and operator"
  #(let [text "{:kind :let :names [\"t\" \"count-up\"] :children [
      {:kind :table :keys [\"\" \"kind\" \"k=v\" \"a\\\"b\\n\\001\"] :children [{:kind :nil} {:kind :str :value \"a\\\"b\\n\\t\\127\195\169\"} {:kind :list :children [{:kind :int :value 1}]} {:kind :list :children []}]}
      {:kind :fn :name \"count-up\" :params [\"n\"] :children [{:kind :local :name \"acc\" :children [{:kind :int :value (- -9223372036854775807 1)}]} {:kind :do :children [{:kind \"+\" :children [{:kind :sym :name \"n\"} {:kind :int :value 9223372036854775807}]}]}]}
      {:kind :var :name \"total\" :children [{:kind :int :value -3}]}
      {:kind :each :names [\"i\" \"v\"] :children [{:kind :call :children [{:kind :sym :name \"ipairs\"} {:kind :sym :name \"xs\"}]} {:kind :set :children [{:kind :sym :name \"total\"} {:kind :bool :value false}]}]}
      {:kind :for :name \"j\" :children [{:kind :int :value 10} {:kind :int :value 1} {:kind :int :value -1} {:kind :set :children [{:kind \".\" :children [{:kind :sym :name \"t\"} {:kind :str :value \"kind\"}]} {:kind :sym :name \"j\"}]}]}
      {:kind :if :children [{:kind \"=\" :children [{:kind :sym :name \"x\"} {:kind :int :value 1}]} {:kind :str :value \"one\"} {:kind :not :children [{:kind :bool :value true}]}]}
      {:kind :call :children [{:kind :fn :params [] :children [{:kind :nil}]}]}
      {:kind :length :children [{:kind :sym :name \"xs\"}]}
      {:kind :table :keys [] :children []}
      {:kind :list :children [
        {:kind \"-\" :children [{:kind :int :value 1}]} {:kind \"*\" :children [{:kind :int :value 2} {:kind :int :value 3}]}
        {:kind \"/\" :children [{:kind :int :value 1} {:kind :int :value 2}]} {:kind \"//\" :children [{:kind :int :value 7} {:kind :int :value 2}]}
        {:kind \"%\" :children [{:kind :int :value 7} {:kind :int :value 2}]} {:kind \"..\" :children [{:kind :str :value \"a\"} {:kind :str :value \"b\"}]}
        {:kind \"<\" :children [{:kind :int :value 1} {:kind :int :value 2}]} {:kind \">\" :children [{:kind :int :value 1} {:kind :int :value 2}]}
        {:kind \"<=\" :children [{:kind :int :value 1} {:kind :int :value 2}]} {:kind \">=\" :children [{:kind :int :value 1} {:kind :int :value 2}]}
        {:kind :and :children [{:kind :bool :value true} {:kind :bool :value false}]} {:kind :or :children [{:kind :bool :value true} {:kind :bool :value false}]}
        {:kind :not= :children [{:kind :int :value 1} {:kind :int :value 2}]}]}
    ]}"
         s (store.open ":memory:")
         exported (export (store.load s (store.insert s (back text))))
         copy (store.open ":memory:")]
     ;; A word is a keyword, and any other kind a quoted string.
     (each [_ op (ipairs ["+" "-" "*" "/" "//" "%" ".." "=" "not=" "<" ">" "<=" ">=" "and" "or" "not"])]
       (has exported (.. "{:kind " (if (op:find "^[a-z-]+$") (.. ":" op) (.. "\"" op "\"")) " :children [") op))
     (same exported (export (store.load copy (store.insert copy (back exported))))))]]
