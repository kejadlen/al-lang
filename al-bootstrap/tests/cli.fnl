;; The `al` command end to end: building programs with the insert commands,
;; then compile, show, and export, and the command line itself: help, usage
;; errors, the guide, and running without `fennel`.
(local h (require :tests.support.harness))
(local {: al : al-ok : al-err : same : has : evaluate} h)

;; (let [fact (fn fact [n] (if (< n 2) 1 (* n (fact (- n 1)))))] (fact 10)),
;; built with the insert commands; returns the let's ID.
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

(fn run [db id] (evaluate (al-ok db :compile id)))

;; A directory for PATH with TOOLS, found on the PATH the tests run with.
(fn path-with [dir name tools]
  (let [bin (.. dir "/" name)]
    (os.execute (.. "mkdir " (h.quote-arg bin)))
    (each [_ tool (ipairs tools)]
      (let [found (h.chomp (. (h.run [:sh :-c (.. "command -v " tool)]) :out))]
        (os.execute (.. "ln -s " (h.quote-arg found) " " (h.quote-arg (.. bin "/" tool))))))
    bin))

;; What `bin/al` needs to start, but not `fennel`.
(fn path-without-fennel [dir] (path-with dir "no-fennel" [:bash :readlink :dirname]))

[["insert-literal prints the new ID, and compile runs"
  #(h.with-db (fn [db]
                (same "1" (al-ok db :insert-literal :42))
                (same "42" (run db "1"))))]

 ["insert-op adds two literals"
  #(h.with-db (fn [db]
                (al-ok db :insert-literal :3)
                (al-ok db :insert-literal :4)
                (al-ok db :insert-op "+" :1 :2)
                (same "7" (run db "3"))))]

 ["show prints a nested expression"
  #(h.with-db (fn [db]
                (al-ok db :insert-literal :2)
                (al-ok db :insert-literal :3)
                (al-ok db :insert-op "*" :1 :2)
                (al-ok db :insert-literal :1)
                (al-ok db :insert-op "+" :3 :4)
                (same "(+ (* 2 3) 1)" (al-ok db :show :5))))]

 ["insert-op refuses the wrong arity"
  #(h.with-db (fn [db]
                (al-ok db :insert-literal :1)
                (has (al-err db :insert-op "+" :1)
                     "a :+ node has at least 2 children (the operands), but this one has 1 children")))]

 ["insert-bool and insert-if compile and show"
  #(h.with-db (fn [db]
                (same "1" (al-ok db :insert-bool :true))
                (same "true" (run db "1"))
                ;; (if (< 3 5) 42 0)
                (al-ok db :insert-literal :3)
                (al-ok db :insert-literal :5)
                (al-ok db :insert-op "<" :2 :3)
                (al-ok db :insert-literal :42)
                (al-ok db :insert-literal :0)
                (let [id (al-ok db :insert-if :4 :5 :6)]
                  (same "42" (run db id))
                  (same "(if (< 3 5) 42 0)" (al-ok db :show id)))))]

 ["export prints a table Fennel loads"
  #(h.with-db (fn [db]
                (al-ok db :insert-literal :3)
                (al-ok db :insert-literal :4)
                (al-ok db :insert-op "+" :1 :2)
                (let [src (al-ok db :export :3)]
                  (has src ":kind \"+\" :children")
                  (same "4" (evaluate (.. "(let [t " src "] (. t.children 2 :value))"))))))]

 ["compile prints Fennel, negative literals included"
  #(h.with-db (fn [db]
                (let [a (al-ok db :insert-literal :7)
                      b (al-ok db :insert-literal :2)
                      c (al-ok db :insert-literal :-7)]
                  (same "(// 7 2)" (al-ok db :compile (al-ok db :insert-op "//" a b)))
                  (same "-4" (run db (al-ok db :insert-op "//" c b))))))]

 ["al works from any directory"
  #(h.with-temp-dir
    (fn [dir]
      (let [in-dir (fn [...] (let [r (h.run [h.al-path "--db" "test.db" ...] {:cwd dir})]
                               (assert (= 0 r.code) r.err)
                               (h.chomp r.out)))
            one (in-dir :insert-literal :1)
            two (in-dir :insert-literal :2)
            sum (in-dir :insert-op "+" one two)]
        (same "(+ 1 2)" (in-dir :compile sum))
        (same "(+ 1 2)" (in-dir :show sum)))))]

 ["without fennel on PATH, al says it is required"
  #(h.with-temp-dir
    (fn [dir]
      (let [db (.. dir "/test.db")
            id (al-ok db :insert-literal :5)
            path (path-without-fennel dir)]
        (each [_ command (ipairs [:compile :show])]
          (let [r (al db command id {:env {:PATH path}})]
            (assert (not= 0 r.code))
            (has r.err "`fennel` is required to run al, and it isn't on PATH"))))))]

 ["without fnlfmt on PATH, show says it is required"
  #(h.with-temp-dir
    (fn [dir]
      (let [db (.. dir "/test.db")
            id (al-ok db :insert-literal :5)
            r (al db :show id {:env {:PATH (path-with dir "no-fnlfmt" [:bash :readlink :dirname :fennel])}})]
        (assert (not= 0 r.code))
        (has r.err "`fnlfmt` is required to format what al prints, and it isn't on PATH"))))]

 ["show lays a long program out on several lines"
  #(h.with-db (fn [db]
                (let [root (al-ok db :import (.. h.root "/al-bootstrap/programs/edit.al.fnl"))
                      shown (al-ok db :show root)]
                  (assert (< 100 (length (h.lines shown))) shown)
                  (assert (= "(do" (. (h.lines shown) 1))))))]

 ["an unknown command is a usage error"
  #(h.with-db (fn [db]
                (let [r (al db :eval :1)]
                  (same 2 r.code)
                  (has r.err "unrecognized subcommand 'eval'"))))]

 ["every command has help and a usage line"
  #(let [help (al-ok nil :--help)
         commands (icollect [_ line (ipairs (h.lines (help:match "^(.-)Other commands:")))]
                    (when (= "  " (line:sub 1 2)) (h.first-word line)))]
     (same 36 (length commands) help)
     (each [_ command (ipairs commands)]
       (each [_ args (ipairs [[:help command] [command :--help]])]
         (has (al-ok nil (table.unpack args)) (.. "Usage: al --db <FILE> " command)
              (table.concat args " ")))))]

 ["a usage error names the problem, the usage, and where to get help"
  #(h.with-db (fn [db]
                (let [r (al db :set-child :1 :x :2)]
                  (same 2 r.code)
                  (same (.. "error: invalid value 'x' for '<POSITION>': expected a 1-based position, a whole number such as 1\n\n"
                            "Usage: al --db <FILE> set-child <PARENT> <POSITION> <CHILD>\n\n"
                            "For more information, try 'al help set-child'.\n")
                        r.err)
                  ;; Nothing ran, so the database wasn't created.
                  (assert (not (h.exists? db))))
                (let [r (al nil :set-child :1 :2 :3)]
                  (same 2 r.code)
                  (has r.err "--db <FILE>"))))]

 ["al __internal skill prints the guide"
  #(same (h.read (.. h.root "/docs/guide.md")) (. (al nil :__internal :skill) :out))]

 ["a recursive factorial built with the CLI shows and runs"
  #(h.with-db (fn [db]
                (let [id (insert-factorial db)]
                  (same "(let [fact (fn fact [n]
             (if (< n 2) 1 (* n (fact (- n 1)))))]
  (fact 10))"
                        (al-ok db :show id))
                  (same "3628800" (run db id)))))]

 ["a function passed as an argument"
  #(h.with-db (fn [db]
                (let [ok (fn [...] (al-ok db ...))
                      f (ok :insert-sym :f)
                      x (ok :insert-sym :x)
                      outer (ok :insert-call f (ok :insert-call f x))
                      twice (ok :insert-fn :f :x :--body outer)
                      n (ok :insert-sym :n)
                      plus (ok :insert-op "+" n (ok :insert-literal :1))
                      inc (ok :insert-fn :n :--body plus)
                      call (ok :insert-call (ok :insert-sym :twice) (ok :insert-sym :inc) (ok :insert-literal :5))
                      id (ok :insert-let (.. "twice=" twice) (.. "inc=" inc) :--body call)]
                  (same "(let [twice (fn [f x] (f (f x)))
      inc (fn [n] (+ n 1))]
  (twice inc 5))"
                        (ok :show id))
                  (same "7" (run db id)))))]

 ["a let name used twice"
  #(h.with-db (fn [db]
                (let [ok (fn [...] (al-ok db ...))
                      value (ok :insert-op "+" (ok :insert-literal :2) (ok :insert-literal :3))
                      square (ok :insert-op "*" (ok :insert-sym :x) (ok :insert-sym :x))
                      id (ok :insert-let (.. "x=" value) :--body square)]
                  (same "(let [x (+ 2 3)] (* x x))" (ok :show id))
                  (same "25" (run db id)))))]

 ["the export of a function kind loads in Fennel"
  #(h.with-db (fn [db]
                (let [src (al-ok db :export (insert-factorial db))]
                  (same "let\tfact\t2\tfn\tfact\tn\tif\tcall\tsym\tfact\t10"
                        (evaluate (.. "(let [t " src " fact (. t.children 1) call (. t.children 2)]
                                         (print t.kind (. t.names 1) (length t.children)
                                                fact.kind fact.name (. fact.params 1) (. fact.children 1 :kind)
                                                call.kind (. call.children 1 :kind) (. call.children 1 :name)
                                                (. call.children 2 :value)))"))))))]

 ["the insert commands refuse bad input"
  #(h.with-db (fn [db]
                (let [one (al-ok db :insert-literal :1)
                      s (al-ok db :insert-string :a)]
                  (each [_ args (ipairs [[:insert-sym :2x] [:insert-sym :fn]
                                         [:insert-fn :x :x :--body one] [:insert-fn :x]
                                         [:insert-call :999] [:insert-let :--body one]
                                         [:insert-let :x :--body one] [:insert-let :x=999 :--body one]
                                         [:insert-op ".." s] [:insert-op :length s s]
                                         [:insert-op :upcase s] [:insert-op ".." s :999]
                                         [:insert-list :999] [:insert-dot one] [:insert-dot :999 one]
                                         [:insert-length :999] [:insert-table :kind=999] [:insert-table :kind]])]
                    (al-err db (table.unpack args))))))]

 ["strings concatenate and compare"
  #(h.with-db (fn [db]
                (let [ok (fn [...] (al-ok db ...))
                      left (ok :insert-op ".." (ok :insert-string :hello) (ok :insert-string ", "))
                      all (ok :insert-op ".." left (ok :insert-string :world))]
                  (same "(.. (.. \"hello\" \", \") \"world\")" (ok :show all))
                  (same "hello, world" (run db all)))
                (let [ok (fn [...] (al-ok db ...))
                      text (ok :insert-call (ok :insert-sym :tostring) (ok :insert-literal :-7))
                      expected (ok :insert-string :-7)
                      eq (ok :insert-op "=" text expected)
                      ne (ok :insert-op "=" text (ok :insert-string :7))]
                  ;; A leading hyphen is a value, not a flag.
                  (same "\"-7\"" (ok :show expected))
                  (same "true" (run db eq))
                  (same "false" (run db ne)))))]

 ["awkward strings round-trip through compile and export"
  #(h.with-db (fn [db]
                (let [value "say \"hi\"\\ \\n\nnext\tline"
                      id (al-ok db :insert-string value)
                      bytes (table.concat [(string.byte value 1 -1)] ",")
                      src (al-ok db :compile id)
                      exported (al-ok db :export id)]
                  (same "\"say \\\"hi\\\"\\\\ \\\\n\\nnext\\009line\"" src)
                  (same bytes (evaluate (.. "(table.concat [(string.byte " src " 1 -1)] \",\")")))
                  (same "{:kind :str :value \"say \\\"hi\\\"\\\\ \\\\n\\nnext\\009line\"}" exported)
                  (same bytes (evaluate (.. "(let [t " exported "] (table.concat [(string.byte t.value 1 -1)] \",\"))"))))))]

 ["a list built, indexed, and measured"
  #(h.with-db (fn [db]
                (let [ok (fn [...] (al-ok db ...))
                      list (ok :insert-list (ok :insert-literal :10) (ok :insert-literal :20))
                      two (ok :insert-literal :2)
                      index (ok :insert-dot list two)]
                  (same "[10 20]" (ok :show list))
                  (same "(. [10 20] 2)" (ok :show index))
                  (same "20" (run db index))
                  (same "2" (run db (ok :insert-length list)))
                  (let [nested (ok :insert-list list (ok :insert-list (ok :insert-literal :30)))
                        last (ok :insert-dot nested two (ok :insert-literal :1))]
                    (same "(. [[10 20] [30]] 2 1)" (ok :show last))
                    (same "30" (run db last))
                    (same "2" (run db (ok :insert-length nested))))
                  (same "0" (run db (ok :insert-length (ok :insert-list)))))))]

 ["a list walked by recursion over its indices"
  ;; (let [sum (fn sum [l i] (if (> i (# l)) 0 (+ (. l i) (sum l (+ i 1)))))] (sum [1 2 3 4] 1))
  #(h.with-db (fn [db]
                (let [ok (fn [...] (al-ok db ...))
                      l (ok :insert-sym :l)
                      i (ok :insert-sym :i)
                      done (ok :insert-op ">" i (ok :insert-length l))
                      next (ok :insert-op "+" i (ok :insert-literal :1))
                      rest (ok :insert-call (ok :insert-sym :sum) l next)
                      total (ok :insert-op "+" (ok :insert-dot l i) rest)
                      body (ok :insert-if done (ok :insert-literal :0) total)
                      sum (ok :insert-fn :--name :sum :l :i :--body body)
                      list (ok :insert-list (ok :insert-literal :1) (ok :insert-literal :2)
                               (ok :insert-literal :3) (ok :insert-literal :4))
                      call (ok :insert-call (ok :insert-sym :sum) list (ok :insert-literal :1))]
                  (same "10" (run db (ok :insert-let (.. "sum=" sum) :--body call))))))]

 ["a compiled reader reads the table al export prints"
  #(h.with-db (fn [db]
                (let [ok (fn [...] (al-ok db ...))
                      exported (ok :export (insert-factorial db))
                      t (ok :insert-sym :t)
                      kind-key (ok :insert-string :kind)
                      reader (ok :insert-fn :t :--body (ok :insert-dot t kind-key))
                      first-kind (ok :insert-dot t (ok :insert-string :children) (ok :insert-literal :1) kind-key)
                      chained (ok :insert-fn :t :--body first-kind)]
                  (same "(fn [t] (. t \"kind\"))" (ok :show reader))
                  (same "let" (evaluate (.. "(" (ok :compile reader) " " exported ")")))
                  (same "fn" (evaluate (.. "(" (ok :compile chained) " " exported ")"))))))]

 ["strings and lists in one program"
  #(h.with-db (fn [db]
                (let [ok (fn [...] (al-ok db ...))
                      l (ok :insert-sym :l)
                      i (ok :insert-sym :i)
                      done (ok :insert-op ">" i (ok :insert-length l))
                      next (ok :insert-op "+" i (ok :insert-literal :1))
                      join-var (ok :insert-sym :join)
                      joined (ok :insert-op ".." (ok :insert-dot l i) (ok :insert-call join-var l next))
                      body (ok :insert-if done (ok :insert-string "") joined)
                      join (ok :insert-fn :--name :join :l :i :--body body)
                      three (ok :insert-call (ok :insert-sym :tostring) (ok :insert-literal :3))
                      list (ok :insert-list (ok :insert-string "a\"") (ok :insert-string ", ") three)
                      call (ok :insert-call join-var list (ok :insert-literal :1))
                      program (ok :insert-let (.. "join=" join) :--body call)]
                  ;; fnlfmt lays the text out, and spells (# l) as (length l).
                  (same "(let [join (fn join [l i]
             (if (> i (length l)) \"\" (.. (. l i) (join l (+ i 1)))))]
  (join [\"a\\\"\" \", \" (tostring 3)] 1))"
                        (ok :show program))
                  (same "a\", 3" (run db program)))))]

 ["the smallest integer stays an integer through export, compile, show, and import"
  #(h.with-temp-dir
    (fn [dir]
      (let [db (.. dir "/test.db")
            ok (fn [...] (al-ok db ...))
            min (tostring math.mininteger)
            id (ok :insert-literal min)
            exported (ok :export id)
            src (ok :compile id)]
        (same "(- -9223372036854775807 1)" (ok :show id))
        (same (.. min "\tinteger") (evaluate (.. "(let [t " exported "] (print t.value (math.type t.value)))")))
        (same "(- -9223372036854775807 1)" src)
        (same (.. min "\tinteger") (evaluate (.. "(let [v " src "] (print v (math.type v)))")))
        (same (tostring (+ math.mininteger 1)) (run db (ok :insert-op "+" id (ok :insert-literal :1))))
        (h.write (.. dir "/min.fnl") exported)
        (let [again (ok :import (.. dir "/min.fnl"))]
          (same exported (ok :export again))
          (same "(- -9223372036854775807 1)" (ok :show again))))))]]
