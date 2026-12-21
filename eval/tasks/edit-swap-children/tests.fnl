;; Hidden tests for the edit-swap-children task.
(local h (require :tests.support.harness))
(local {: al : al-ok : al-err : same : has : evaluate} h)

(fn no-position [id kind position allowed]
  (.. "entity " id " (" kind " node) has no position " position
      " for swap-children: " allowed))

[["swap-children exchanges an operator's operands"
  #(h.with-db (fn [db]
                (let [ten (al-ok db :insert-literal :10)
                      three (al-ok db :insert-literal :3)
                      minus (al-ok db :insert-op "-" ten three)]
                  (same "" (al-ok db :swap-children minus :1 :2))
                  (same "-7" (evaluate (al-ok db :compile minus)))
                  (al-ok db :swap-children minus :2 :1)
                  (same "7" (evaluate (al-ok db :compile minus))))))]

 ["swap-children reaches a call's callee"
  #(h.with-db (fn [db]
                (let [f (al-ok db :insert-sym :tostring)
                      five (al-ok db :insert-literal :5)
                      six (al-ok db :insert-literal :6)
                      call (al-ok db :insert-call f five six)]
                  (al-ok db :swap-children call :3 :1)
                  (same "(6 5 tostring)" (al-ok db :compile call)))))]

 ["a let's names stay at their positions, and a binding swaps with the body"
  #(h.with-db (fn [db]
                (let [ten (al-ok db :insert-literal :10)
                      three (al-ok db :insert-literal :3)
                      x (al-ok db :insert-sym :x)
                      y (al-ok db :insert-sym :y)
                      body (al-ok db :insert-op "-" x y)
                      root (al-ok db :insert-let (.. "x=" ten) (.. "y=" three) :--body body)]
                  (al-ok db :swap-children root :1 :2)
                  (same "(let [x 3 y 10] (- x y))" (al-ok db :compile root))
                  (same "-7" (evaluate (al-ok db :compile root)))
                  (al-ok db :swap-children root :3 :2)
                  (same "(let [x 3 y (- x y)] 10)" (al-ok db :compile root)))))]

 ["a table's keys stay at their positions"
  #(h.with-db (fn [db]
                (let [one (al-ok db :insert-literal :1)
                      two (al-ok db :insert-literal :2)
                      t (al-ok db :insert-table (.. "a=" one) (.. "b=" two))]
                  (al-ok db :swap-children t :1 :2)
                  (same "{\"a\" 2 \"b\" 1}" (al-ok db :compile t)))))]

 ["the same position twice changes nothing"
  #(h.with-db (fn [db]
                (let [ten (al-ok db :insert-literal :10)
                      three (al-ok db :insert-literal :3)
                      minus (al-ok db :insert-op "-" ten three)]
                  (same "" (al-ok db :swap-children minus :2 :2))
                  (same "(- 10 3)" (al-ok db :compile minus)))))]

 ["a node with no children is refused"
  #(h.with-db (fn [db]
                (let [five (al-ok db :insert-literal :5)
                      empty (al-ok db :insert-list)]
                  (has (al-err db :swap-children five :1 :1)
                       (no-position five "an `int`" 1 "it has no children"))
                  (has (al-err db :swap-children empty :1 :2)
                       (no-position empty "a `list`" 1 "it has no children")))))]

 ["a position past the children is refused, I first, and nothing changes"
  #(h.with-db (fn [db]
                (let [ten (al-ok db :insert-literal :10)
                      three (al-ok db :insert-literal :3)
                      minus (al-ok db :insert-op "-" ten three)
                      allowed "its children are at positions 1 to 2"]
                  (has (al-err db :swap-children minus :1 :3)
                       (no-position minus "a `-`" 3 allowed))
                  (has (al-err db :swap-children minus :5 :3)
                       (no-position minus "a `-`" 5 allowed))
                  (has (al-err db :swap-children minus :3 :1)
                       (no-position minus "a `-`" 3 allowed))
                  (same "(- 10 3)" (al-ok db :compile minus)))))]

 ["a swap the checker refuses is reported and not written"
  #(h.with-db (fn [db]
                (let [x (al-ok db :insert-sym :x)
                      one (al-ok db :insert-literal :1)
                      s (al-ok db :insert-set x one)
                      before (al-ok db :export s)]
                  (has (al-err db :swap-children s :1 :2)
                       "a :set node assigns to a :sym or a :. node, but its target is a :int node")
                  (same before (al-ok db :export s)))))]

 ["al help lists swap-children among the edit commands and describes it"
  #(let [help (al-ok nil :help)
         edits (help:match "Edit trees in place:\n(.-)\n\n")]
     (assert edits help)
     (has (.. "\n" edits) "\n  swap-children ")
     (let [about (al-ok nil :help :swap-children)]
       (has about "Usage: al --db <FILE> swap-children <PARENT> <I> <J>")
       (has about "<I>")
       (has about "<J>")))]

 ["every command has help and a usage line"
  #(let [help (al-ok nil :--help)
         commands (icollect [_ line (ipairs (h.lines (help:match "^(.-)Other commands:")))]
                    (when (= "  " (line:sub 1 2)) (h.first-word line)))]
     (same 37 (length commands) help)
     (each [_ command (ipairs commands)]
       (each [_ args (ipairs [[:help command] [command :--help]])]
         (has (al-ok nil (table.unpack args)) (.. "Usage: al --db <FILE> " command)
              (table.concat args " ")))))]

 ["set-child still replaces one child"
  #(h.with-db (fn [db]
                (let [ten (al-ok db :insert-literal :10)
                      three (al-ok db :insert-literal :3)
                      five (al-ok db :insert-literal :5)
                      minus (al-ok db :insert-op "-" ten three)]
                  (al-ok db :set-child minus :2 five)
                  (same "(- 10 5)" (al-ok db :compile minus)))))]]
