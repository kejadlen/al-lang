;; Tests of the export labelling the else branch of an if.
(local h (require :tests.support.harness))
(local fennel (require :fennel))
(local export (require :export))
(local {: same : has} h)

(fn int [v] {:kind :int :value v})
(fn yes [] {:kind :bool :value true})
(fn no [] {:kind :bool :value false})

[["an if with an else labels the else branch"
  #(same "{:kind :if :children [\n{:kind :bool :value true}\n{:kind :int :value 1}\n; else\n{:kind :int :value 2}\n]}"
         (export {:kind :if :children [(yes) (int 1) (int 2)]}))]
 ["an if with no else gets no label"
  #(same "{:kind :if :children [\n{:kind :bool :value true}\n{:kind :int :value 1}\n]}"
         (export {:kind :if :children [(yes) (int 1)]}))]
 ["only the last child of a long if with an else is labelled"
  #(same "{:kind :if :children [\n{:kind :bool :value true}\n{:kind :int :value 1}\n{:kind :bool :value false}\n{:kind :int :value 2}\n; else\n{:kind :int :value 3}\n]}"
         (export {:kind :if :children [(yes) (int 1) (no) (int 2) (int 3)]}))]
 ["a long if with no else gets no label"
  #(let [text (export {:kind :if :children [(yes) (int 1) (no) (int 2)]})]
     (assert (not (text:find "; else" 1 true)) text))]
 ["a nested if is labelled inside a let"
  #(same "{:kind :let :names [\"x\"] :children [\n; x\n{:kind :if :children [\n{:kind :bool :value true}\n{:kind :int :value 1}\n; else\n{:kind :int :value 2}\n]}\n; in\n{:kind :sym :name \"x\"}\n]}"
         (export {:kind :let :names [:x]
                  :children [{:kind :if :children [(yes) (int 1) (int 2)]} {:kind :sym :name :x}]}))]
 ["an else that is itself an if is labelled, and so is its own else"
  #(same "{:kind :if :children [\n{:kind :bool :value true}\n{:kind :int :value 1}\n; else\n{:kind :if :children [\n{:kind :bool :value false}\n{:kind :int :value 2}\n; else\n{:kind :int :value 3}\n]}\n]}"
         (export {:kind :if :children [(yes) (int 1) {:kind :if :children [(no) (int 2) (int 3)]}]}))]
 ["lets and tables keep their labels"
  #(do (same "{:kind :let :names [\"a\"] :children [\n; a\n{:kind :int :value 1}\n; in\n{:kind :sym :name \"a\"}\n]}"
             (export {:kind :let :names [:a] :children [(int 1) {:kind :sym :name :a}]}))
       (same "{:kind :table :keys [\"k\"] :children [\n; \"k\"\n{:kind :int :value 1}\n]}"
             (export {:kind :table :keys [:k] :children [(int 1)]})))]
 ["the labelled export reads back as the same tree"
  #(let [t {:kind :if :children [(yes) (int 1) (no) (int 2) {:kind :list :children [(int 3)]}]}]
     (same (fennel.view t) (fennel.view (fennel.eval (export t)))))]
 ["a node with children puts each child on its own line, in order, with the else labelled"
  #(let [t {:kind :if :children [{:kind "=" :children [(int 1) (int 1)]} (int 42) (int 0)]}
         text (export t)]
     (same "{:kind :if :children [\n{:kind \"=\" :children [\n{:kind :int :value 1}\n{:kind :int :value 1}\n]}\n{:kind :int :value 42}\n; else\n{:kind :int :value 0}\n]}" text)
     (same (fennel.view t) (fennel.view (fennel.eval text)))
     (let [op (fennel.eval (export {:kind "-" :children [(int 10) (int 3)]}))]
       (same "-2103" (.. op.kind (length op.children) (. op.children 1 :value) (. op.children 2 :value)))))]
 ["wrapping a node in an if with an else only adds the new node's lines and its label"
  ;; (let [x (+ 1 2)] (f x (- 3 4))), wrapping (+ 1 2), (- 3 4), and the
  ;; call, in each of an if's three positions.
  #(let [text "{:kind :let :names [\"x\"] :children [\n; x\n{:kind \"+\" :children [\n{:kind :int :value 1}\n{:kind :int :value 2}\n]}\n; in\n{:kind :call :children [\n{:kind :sym :name \"f\"}\n{:kind :sym :name \"x\"}\n{:kind :- :children [\n{:kind :int :value 3}\n{:kind :int :value 4}\n]}\n]}\n]}"
         expected ["; else" "]}" "{:kind :bool :value true}" "{:kind :if :children [" "{:kind :int :value 0}"]]
     (same text (export (fennel.eval text)))
     ;; Where each target sits: [parent's path from the root, position].
     (each [_ [path at] (ipairs [[[] 1] [[2] 3] [[] 2]])]
       (for [position 1 3]
         (let [t (fennel.eval text)
               parent (accumulate [node t _ i (ipairs path)] (. node.children i))
               wrapper {:kind :if :children [(yes) (int 0)]}]
           (table.insert wrapper.children position (. parent.children at))
           (tset parent.children at wrapper)
           (same expected (h.added-lines text (export t)) (.. "at " position))))))]
 ["al export prints the label, and al import reads it back"
  #(h.with-temp-dir
     (fn [dir]
       (let [db (.. dir "/test.db")
             source "{:kind :if :children [{:kind :bool :value true} {:kind :int :value 1} {:kind :int :value 2}]}"
             id (h.al-ok db :import "-" {:stdin source})
             printed (h.al-ok db :export id)
             again (h.al-ok db :import "-" {:stdin printed})]
         (has printed "; else")
         (same printed (h.al-ok db :export again)))))]]
