;; The outline program (programs/outline.al.fnl, compiled to outline.fnl):
;; `al tree` and `al path`, on trees from the store, which numbers nodes as
;; `al import` does, children first.
(local h (require :tests.support.harness))
(local fennel (require :fennel))
(local outline (require :outline))
(local store (require :store))
(local {: same : has} h)

;; A store holding TEXT, an export-form tree, and the root's ID.
(fn stored [text]
  (let [s (store.open ":memory:")]
    (values s (store.insert s (fennel.eval text)))))

(fn tree-of [s id ?depth] (outline {:tree (store.load s id) :max-depth ?depth}))
(fn path-of [s id] (outline (store.chains s id)))

[["outlines every kind with IDs and positions"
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
 3       1: <
 1         1: sym x
 2         2: int -3
 4       2: bool true
 7       3: .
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
     ;; A leaf at the depth limit has nothing left out.
     (same "1 sym x" (tree-of s 1 0)))]

 ["path labels let bindings, and stops at the cap"
  #(let [(s root) (stored "{:kind :let :names [\"f\"]
                            :children [{:kind :fn :params [\"x\"] :children [{:kind :sym :name \"x\"}]}
                                       {:kind :call :children [{:kind :sym :name \"f\"} {:kind :int :value 7}]}]}")]
     ;; IDs: x 1, fn 2, f 3, 7 4, call 5, let 6.
     (same 6 root)
     (same "6 let [f]\n5   2 body: call\n4     2: int 7" (path-of s 4))
     (same "6 let [f]\n2   1 f: fn [x]" (path-of s 2))
     (same "6 let [f]" (path-of s 6))
     ;; A leaf under more parents than the cap prints the cap, then a note.
     (let [leaf (store.insert s {:kind :int :value 1})]
       (for [_ 1 21] (store.insert s {:kind :list :children [{:id leaf}]}))
       (let [text (path-of s leaf)]
         (same 20 (select 2 (text:gsub "path " "")))
         (assert (text:find "the rest are left out$") text))))]

 ["outlines Fennel forms with their roles"
  #(let [(s root) (stored "{:kind :fn :name \"f\" :params [\"xs\"] :children [
{:kind :var :name \"n\" :children [{:kind :int :value 0}]}
{:kind :each :names [\"_\" \"v\"] :children [
 {:kind :call :children [{:kind :sym :name \"ipairs\"} {:kind :sym :name \"xs\"}]}
 {:kind :set :children [{:kind :sym :name \"n\"} {:kind \"+\" :children [{:kind :sym :name \"n\"} {:kind :sym :name \"v\"}]}]}]}
{:kind :for :name \"i\" :children [{:kind :int :value 1} {:kind :int :value 2} {:kind :int :value 1} {:kind :nil}]}
{:kind :table :keys [\"kind\" \"a b\"] :children [{:kind :str :value \"x\"} {:kind \".\" :children [{:kind :sym :name \"xs\"} {:kind :int :value 1}]}]}
{:kind :let :names [\"y\"] :children [{:kind :nil} {:kind :local :name \"z\" :children [{:kind :nil}]} {:kind :do :children [{:kind :sym :name \"y\"}]}]}]}")]
     (same "28 fn f [xs]
 2   1: var n
 1     1: int 0
11   2: each [_ v]
 5     1 iterator: call
 3       1: sym ipairs
 4       2: sym xs
10     2 body: set
 6       1 target: sym n
 9       2 value: +
 7         1: sym n
 8         2: sym v
16   3: for i
12     1 start: int 1
13     2 stop: int 2
14     3 step: int 1
15     4 body: nil
21   4: table
17     1 \"kind\": str \"x\"
20     2 \"a b\": .
18       1: sym xs
19       2: int 1
27   5: let [y]
22     1 y: nil
24     2 body: local z
23       1: nil
26     3 body: do
25       1: sym y" (tree-of s root))
     (same "28 fn f [xs]\n27   5: let [y]\n26     3 body: do\n25       1: sym y" (path-of s 25)))]]
