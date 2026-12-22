;; Changing al's own programs, on a copy of al-bootstrap: import a program,
;; edit it with the `al` commands, export it over its source, regenerate,
;; and bootstrap. `just bootstrap` and `just reseed` run the same
;; bootstrap.sh commands.
(local h (require :tests.support.harness))
(local {: al-ok : same : has} h)

(local bootstrap-dir (.. h.root "/al-bootstrap"))
(local programs [:compiler :shared :show :check :export :outline :edit :store :cli])

;; Calls (f dir) with DIR laid out like al-bootstrap: its programs and their
;; generated Fennel.
(fn with-copy [f]
  (h.with-temp-dir
   (fn [dir]
     (os.execute (.. "mkdir " (h.quote-arg (.. dir "/programs"))))
     (each [_ name (ipairs programs)]
       (let [compiled (if (= name :compiler) :seed name)]
         (h.write (.. dir "/programs/" name ".al.fnl") (h.read (.. bootstrap-dir "/programs/" name ".al.fnl")))
         (h.write (.. dir "/" compiled ".fnl") (h.read (.. bootstrap-dir "/" compiled ".fnl")))))
     (f dir))))

;; `bootstrap.sh COMMAND AL DIR DIR/out ARGS...`.
(fn script [dir command ...]
  (h.run [(.. bootstrap-dir "/bootstrap.sh") command h.al-path dir (.. dir "/out") ...]))

;; The ID of the one node under ROOT whose `al tree` line contains TEXT.
(fn find [db root text] (h.id-containing (al-ok db :tree root) text))

;; Runs the compiled program DIR/PROGRAM on TREE with driver.fnl, loading
;; the shared.fnl in DIR.
(fn drive [dir program tree]
  (h.write (.. dir "/tree.fnl") tree)
  (let [r (h.run [:fennel :--add-fennel-path (.. dir "/?.fnl") (.. bootstrap-dir "/driver.fnl") (.. dir "/" program) (.. dir "/tree.fnl")])]
    (assert (= 0 r.code) r.err)
    r.out))

;; The lines of A and of B between the lines they start and end with in
;; common: what an edit replaced, and with what.
(fn changed-region [a b]
  (let [a (h.lines a) b (h.lines b)]
    (var prefix 0)
    (while (and (< prefix (math.min (length a) (length b))) (= (. a (+ prefix 1)) (. b (+ prefix 1))))
      (set prefix (+ prefix 1)))
    (var suffix 0)
    (while (and (< suffix (- (math.min (length a) (length b)) prefix))
                (= (. a (- (length a) suffix)) (. b (- (length b) suffix))))
      (set suffix (+ suffix 1)))
    [(fcollect [i (+ prefix 1) (- (length a) suffix)] (. a i))
     (fcollect [i (+ prefix 1) (- (length b) suffix)] (. b i))]))

[["the checked-in programs bootstrap"
  #(with-copy (fn [dir]
                (let [r (script dir :bootstrap)]
                  (assert (= 0 r.code) r.err)
                  (has r.out "are identical")
                  (has r.out "is current"))))]

 ["edit programs through the store, then reseed"
  #(with-copy
    (fn [dir]
      (let [db (.. dir "/edit.db")
            compiler-file (.. dir "/programs/compiler.al.fnl")
            show-file (.. dir "/programs/show.al.fnl")
            compiler-before (h.read compiler-file)
            show-before (h.read show-file)]
        ;; The compiler: print length as (# x), as show does, with set-value.
        (let [compiler (al-ok db :import compiler-file)]
          (al-ok db :set-value (find db compiler "str \"(length \"") "(# ")
          (h.write compiler-file (.. (al-ok db :export compiler) "\n")))
        ;; The show program: show length as (length x), as the compiler did,
        ;; by putting an imported subtree in place of the "(# " string.
        (let [show (al-ok db :import show-file)
              hash (find db show "str \"(# \"")
              (parent position) (string.match (al-ok db :parents hash) "^(%S+) (%S+)$")
              head (al-ok db :import :- {:stdin "{:kind \"..\" :children [{:kind :str :value \"(len\"} {:kind :str :value \"gth \"}]}"})]
          (al-ok db :set-child parent position head)
          (h.write show-file (.. (al-ok db :export show) "\n")))
        ;; Each source changed only where it was edited.
        (let [[old new] (changed-region compiler-before (h.read compiler-file))]
          (same 1 (length old))
          (same (table.concat new "\n") (pick-values 1 (: (. old 1) :gsub "\"%(length \"" "\"(# \""))))
        ;; fnlfmt puts a node's first field on its parent's line, so the
        ;; swapped node's two lines go, and the new subtree's five come.
        (let [[old new] (changed-region show-before (h.read show-file))]
          (same 2 (length old))
          (has (table.concat old "\n") ":value \"(# \"}")
          (same 5 (length new))
          (has (. new 1) "{:kind \"..\"")
          (has (table.concat new "\n") ":value \"(len\"}"))
        ;; The generated files are now stale.
        (let [stale (script dir :bootstrap)]
          (assert (not= 0 stale.code))
          (has stale.err "seed.fnl is stale")
          (has stale.err "Run `just reseed`"))
        ;; `just reseed`, then `just bootstrap`.
        (let [reseed (script dir :regenerate (.. dir "/seed.fnl"))]
          (assert (= 0 reseed.code) reseed.err))
        (let [fresh (script dir :bootstrap)]
          (assert (= 0 fresh.code) fresh.err))
        ;; The fixed point is the edited compiler compiled by itself, so its
        ;; own length reads are (# ...) too.
        (let [seed (h.read (.. dir "/seed.fnl"))]
          (has seed "\"(# \"")
          (has seed "(# node.children)")
          (assert (not (seed:find "(length " 1 true)))
          (has seed "al-bootstrap/programs/compiler.al.fnl"))
        (has (h.read (.. dir "/show.fnl")) "al-bootstrap/programs/show.al.fnl")
        ;; The regenerated seed compiles length as (# x), and the regenerated
        ;; show program shows it as (length x).
        (let [tree "{:kind :length :children [{:kind :list :children [{:kind :int :value 1}]}]}"]
          (same "(# [1])\n" (drive dir "seed.fnl" tree))
          (same "(length [1])\n" (drive dir "show.fnl" tree))))))]

 ["edit the shared program, then reseed until the seed and shared.fnl settle"
  ;; Escaping a tab as \009 instead of \t changes how the shared program's
  ;; own "\t" compiles, so regenerate needs a second pass.
  #(with-copy
    (fn [dir]
      (let [db (.. dir "/edit.db")
            shared-file (.. dir "/programs/shared.al.fnl")
            shared (al-ok db :import shared-file)]
        (al-ok db :set-value (find db shared "str \"\\\\t\"") "\\009")
        (h.write shared-file (.. (al-ok db :export shared) "\n"))
        (let [stale (script dir :bootstrap)]
          (assert (not= 0 stale.code))
          (has stale.err "shared.fnl is stale"))
        (let [reseed (script dir :regenerate (.. dir "/seed.fnl"))]
          (assert (= 0 reseed.code) reseed.err)
          (same 3 (select 2 (reseed.out:gsub "wrote [^\n]*/shared%.fnl" ""))))
        (let [fresh (script dir :bootstrap)]
          (assert (= 0 fresh.code) fresh.err))
        (has (h.read (.. dir "/shared.fnl")) "(= c \"\\009\") \"\\\\009\"")
        (same "\"\\009\"\n" (drive dir "seed.fnl" "{:kind :str :value \"\\t\"}")))))]

 ["bootstrap fails clearly on a source that doesn't import"
  #(with-copy (fn [dir]
                (h.write (.. dir "/programs/show.al.fnl") "{:kind :int :value}\n")
                (let [r (script dir :bootstrap)]
                  (assert (not= 0 r.code))
                  (has r.err "couldn't import")
                  (has r.err "show.al.fnl"))))]]
