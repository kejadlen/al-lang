;; fennel --add-fennel-path al-bootstrap/?.fnl al-bootstrap/tests/run.fnl eval/tools/tests.fnl
;;
;; Tests of alx (eval/tools/alx.fnl), run as a model would run it: as a
;; command, against a store holding one small program.
(local h (require :tests.support.harness))
(local {: same : has} h)

(local alx-path (.. h.root "/eval/tools/bin/alx"))

;; (do (fn double [x] (* x 2)) (local limit 10) (let [a 1 b 2] (double (+ a b))))
;; IDs, children first: x 1, 2 2, * 3, fn 4, 10 5, local 6, 1 7, 2 8,
;; double 9, a 10, b 11, + 12, call 13, let 14, do 15.
(local program
  "{:kind :do :children [
     {:kind :fn :name \"double\" :params [\"x\"]
      :children [{:kind \"*\" :children [{:kind :sym :name \"x\"} {:kind :int :value 2}]}]}
     {:kind :local :name \"limit\" :children [{:kind :int :value 10}]}
     {:kind :let :names [\"a\" \"b\"]
      :children [{:kind :int :value 1} {:kind :int :value 2}
                 {:kind :call :children [{:kind :sym :name \"double\"}
                                         {:kind \"+\" :children [{:kind :sym :name \"a\"} {:kind :sym :name \"b\"}]}]}]}]}")

;; Runs F with `alx`, a function of the arguments and an optional fragment
;; that returns {:out :err :code}, on a fresh store holding the program as
;; `demo`, whose root is 15. alx runs on a copy of the pinned commit's
;; programs, as it does in the eval, not on this checkout's.
(fn with-store [f]
  (h.with-db
    (fn [db]
      (let [pinned (.. db ".pinned")
            copied (h.run [(.. h.root "/eval/bin/pinned-copy") pinned])
            _ (assert (= 0 copied.code) copied.err)
            root (h.al-ok db :import :- {:stdin program})]
        (h.write (.. db ".roots") (.. "demo " root "\n"))
        (let [result [(pcall f (fn [args ?fragment]
                                 (h.run [alx-path (table.unpack args)]
                                        {:env {:ALX_DB db :ALX_PINNED pinned} :stdin ?fragment})))]]
          (os.remove (.. db ".roots"))
          (assert (. result 1) (. result 2)))))))

(fn ok [alx args ?fragment]
  (let [r (alx args ?fragment)]
    (assert (= 0 r.code) (.. (table.concat args " ") "\n" r.err))
    (h.chomp r.out)))

;; alx ARGS must fail with CODE; returns its stderr.
(fn refused [alx args ?fragment ?code]
  (let [r (alx args ?fragment)]
    (same (or ?code 1) r.code (.. (table.concat args " ") "\n" r.out r.err))
    r.err))

;; Text with each run of whitespace as one space, so a test of what a
;; program is doesn't depend on how fnlfmt lays it out.
(fn flat [text] (pick-values 1 (text:gsub "%s+" " ")))

(local shown "(do (fn double [x] (* x 2)) (local limit 10) (let [a 1 b 2] (double (+ a b))))")

[["programs lists each program and its root"
  #(with-store (fn [alx] (same "demo 15" (ok alx [:programs]))))]
 ["show prints a subtree as Fennel"
  #(with-store (fn [alx]
                 (same shown (flat (ok alx [:show :15])))
                 (same "(fn double [x] (* x 2))" (ok alx [:show :4]))))]
 ["outline prints nodes with IDs, to a depth"
  #(with-store (fn [alx]
                 (same "15 do\n 4   1: fn double [x] ...\n 6   2: local limit ...\n14   3: let [a b] ..."
                       (ok alx [:outline :15 :--depth :1]))
                 (same "4 fn double [x]\n3   1: *\n1     1: sym x\n2     2: int 2" (ok alx [:outline :4]))))]
 ["find matches by name, kind, and text, and says where"
  #(with-store (fn [alx]
                 (same "4\tfn double [x]\n9\tsym double" (ok alx [:find :demo :--name :double]))
                 (same "4\tfn double [x]" (ok alx [:find :demo :--name :double :--kind :fn]))
                 (same "1\tsym x\tin fn double" (ok alx [:find :demo :--name :x :--kind :sym]))
                 (same "6\tlocal limit" (ok alx [:find :demo :--text :imi]))
                 (has (refused alx [:find :demo :--name :nope]) "nothing matches")
                 (has (refused alx [:find :other :--kind :fn]) "no program named other")
                 (has (refused alx [:find :demo] nil 2) "at least one of --name, --kind, and --text")))]
 ["replace puts a fragment in a node's place"
  #(with-store (fn [alx]
                 (let [new (ok alx [:replace :3] "(+ x x)")]
                   (same "(fn double [x] (+ x x))" (ok alx [:show :4]))
                   (same (.. " 4 fn double [x]\n" new "   1: + ...") (ok alx [:outline :4 :--depth :1])))))]
 ["a fragment can wrap the node it replaces, and reuse others, by ID"
  #(with-store (fn [alx]
                 (ok alx [:replace :3] "(if (< x $5) $3 x)")
                 (same "(fn double [x] (if (< x 10) (* x 2) x))" (ok alx [:show :4]))
                 ;; The ten is one node in two places now.
                 (same "(do (fn double [x] (if (< x 10) (* x 2) x)) (local limit 10) (let [a 1 b 2] (double (+ a b))))"
                       (flat (ok alx [:show :15])))))]
 ["a fragment that is only a reference puts that node there"
  #(with-store (fn [alx]
                 (same "5" (ok alx [:replace :2] "$5"))
                 (same "(fn double [x] (* x 10))" (ok alx [:show :4]))))]
 ["insert adds a child, a binding with --name, and remove takes one out"
  #(with-store (fn [alx]
                 (ok alx [:insert :15 :2] "(fn triple [x] (* x 3))")
                 (ok alx [:insert :14 :3 :--name :c] "(triple a)")
                 (same "(do (fn double [x] (* x 2)) (fn triple [x] (* x 3)) (local limit 10) (let [a 1 b 2 c (triple a)] (double (+ a b))))"
                       (flat (ok alx [:show :15])))
                 (ok alx [:remove :15 :3])
                 (ok alx [:remove :14 :2])
                 (same "(do (fn double [x] (* x 2)) (fn triple [x] (* x 3)) (let [a 1 c (triple a)] (double (+ a b))))"
                       (flat (ok alx [:show :15])))))]
 ["a fragment Al can't hold is refused, and the program is unchanged"
  #(with-store (fn [alx]
                 (each [_ [fragment needle] (ipairs [["(when x 1)" "`when` is a Fennel special form or built-in macro"]
                                                     ["(let [[a b] x] a)" "Al binds plain names only"]
                                                     ["1.5" "Al has no floats"]
                                                     ["(+ x 1) (+ x 2)" "found more; wrap several in (do ...)"]
                                                     ["" "found none"]
                                                     ["(+ x)" "a :+ node has at least 2 children"]
                                                     ["(for [i 1 3] i)" "a for needs a name, a start, a stop, and a step"]
                                                     ["(* x $999)" "entity not found: 999"]])]
                   (has (refused alx [:replace :3] fragment) needle fragment))
                 (same shown (flat (ok alx [:show :15])))))]
 ["an edit the checker refuses changes nothing"
  #(with-store (fn [alx]
                 ;; A set's target must be a sym or a `.`.
                 (ok alx [:replace :13] "(set limit 1)")
                 (let [target (h.first-word (. (h.lines (ok alx [:outline :14])) 5))]
                   (has (refused alx [:replace target] "5") "a :set node assigns to a :sym or a :. node")
                   (same "(let [a 1 b 2] (set limit 1))" (flat (ok alx [:show :14]))))
                 (has (refused alx [:remove :4 :1]) "a :fn node has at least 1 child")
                 (has (refused alx [:insert :14 :9] "1") "position")
                 (same "(fn double [x] (* x 2))" (ok alx [:show :4]))))]
 ["a root can't be replaced, and a node can't go inside itself"
  #(with-store (fn [alx]
                 (has (refused alx [:replace :15] "(do 1)") "entity 15 is a program's root")
                 (has (refused alx [:replace :3] "(+ $4 1)") "the tree would contain itself")
                 (same shown (flat (ok alx [:show :15])))))]
 ["a bad command line is a usage error"
  #(with-store (fn [alx]
                 (has (refused alx [:bogus] nil 2) "unknown command bogus")
                 (has (refused alx [:show] nil 2) "alx show takes 1 argument, not 0")
                 (has (refused alx [:show :x] nil 2) "expected an entity ID")
                 (has (refused alx [:outline :4 :--deep :1] nil 2) "unknown option --deep")
                 (has (ok alx [:help]) "alx replace ID")))]
 ["without ALX_DB it says what is missing"
  #(let [r (h.run [alx-path :show :1])]
     (same 1 r.code)
     (has r.err "ALX_DB isn't set"))]]
