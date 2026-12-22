;; The programs' sources in al-bootstrap/programs: kept in export form,
;; compiled to the checked-in Fennel, accepted by the checker, and sharing
;; their helpers. The checked-in programs as a whole are the bootstrap's.
(local h (require :tests.support.harness))
(local fennel (require :fennel))
(local export (require :export))
(local check (require :check))
(local seed (require :seed))
(local {: same : has : al-ok} h)

(local dir (.. h.root "/al-bootstrap"))
(local names [:compiler :shared :show :check :export :outline :edit :store :cli])
(fn source [name] (.. dir "/programs/" name ".al.fnl"))

;; A generated file without its header.
(fn body [text] (text:sub (+ 1 (text:find "\n(" 1 true))))

;; The helpers a program's top-level do defines, as name -> one-line text.
(fn definitions [name]
  (collect [_ form (ipairs (. (fennel.dofile (source name)) :children))]
    (when (and form.name (not= form.kind :var))
      (values form.name (fennel.view form {:one-line? true})))))

[["each source is in export form, so an edit's diff shows only the edit"
  #(each [_ name (ipairs names)]
     (same (h.read (source name)) (.. (h.fnlfmt (export (fennel.dofile (source name)))) "\n")
           (.. (source name) " isn't what `al export` prints for it. Import it and export it back over the file (see docs/guide.md).")))]

 ["the compiler as written is the program the seed was compiled from"
  #(same (body (h.read (.. dir "/seed.fnl"))) (.. (seed (fennel.dofile (source :compiler))) "\n"))]

 ["the compiler and the show program begin with the same helpers"
  #(let [first-five (fn [name] (fcollect [i 1 5] (. (fennel.dofile (source name)) :children i)))
         compiler (first-five :compiler)
         show (first-five :show)]
     (same "map shared string->fennel plain-forms as-written" (table.concat (icollect [_ f (ipairs compiler)] f.name) " "))
     (for [i 1 5] (same (fennel.view (. compiler i)) (fennel.view (. show i)))))]

 ["the shared program alone defines string->fennel and label-in, and the others bind them from it"
  #(let [one-line (fn [form] (fennel.view form {:one-line? true}))
         require-shared (one-line {:kind :local :name :shared
                                   :children [{:kind :call :children [{:kind :sym :name "require"} {:kind :str :value "shared"}]}]})]
     (each [_ helper (ipairs [:string->fennel :label-in])]
       (let [defines (fn [name]
                       (accumulate [found false _ form (ipairs (. (fennel.dofile (source name)) :children))]
                         (or found (and (= form.kind :fn) (= form.name helper)))))
             users (icollect [_ name (ipairs names)]
                     (when (and (not= name :shared) (. (definitions name) helper)) name))]
         (same "shared" (table.concat (icollect [_ name (ipairs names)] (when (defines name) name)) " ") helper)
         (assert (<= 2 (length users)) (.. helper " is used by fewer than two programs"))
         (each [_ name (ipairs users)]
           (same (one-line {:kind :local :name helper :children [{:kind :sym :name (.. "shared." helper)}]})
                 (. (definitions name) helper) name)
           (same require-shared (. (definitions name) :shared) name)))))]

 ["the helpers still copied are the same in every program that defines one"
  #(let [all (collect [_ name (ipairs names)] (values name (definitions name)))]
     (each [_ helper (ipairs [:map :plain-forms :as-written :leaf?])]
       (let [copies (icollect [_ name (ipairs names)]
                      (let [text (. all name helper)] (when text [name text])))]
         (assert (<= 2 (length copies)) (.. helper " is in fewer than two programs"))
         (each [_ [name text] (ipairs copies)]
           (same (. copies 1 2) text (.. helper " differs in " (. copies 1 1) " and " name))))))]

 ["the checker accepts every program, and every example but the unknown kind"
  #(do (each [_ name (ipairs names)]
         (same "" (check (fennel.dofile (source name))) name))
       (same ["unknown kind"]
             (icollect [_ example (ipairs (fennel.dofile (.. dir "/examples.fnl")))]
               (when (not= "" (check example.program)) example.name))))]

 ["adding an arm to the compiler's dispatch only adds its lines"
  ;; A kind is a condition and a branch in compile-node's one multi-branch
  ;; if, inserted with insert-child and exported over the source.
  #(h.with-db
    (fn [db]
      (let [before (h.read (source :compiler))
            root (al-ok db :import (source :compiler))
            tree (h.lines (al-ok db :tree root))
            ok (fn [...] (al-ok db ...))]
        (var at nil)
        (each [i line (ipairs tree)] (when (and (= nil at) (line:find "target: sym compile-node" 1 true)) (set at i)))
        (var dispatch nil)
        (for [i at (length tree)]
          (when (and (= nil dispatch) (: (. tree i) :find "body: if$")) (set dispatch (h.first-word (. tree i)))))
        ;; (= kind "frob") (unknown kind), as the dispatch's first arm.
        (let [kind (ok :insert-sym :kind)
              is-frob (ok :insert-op "=" kind (ok :insert-string :frob))
              compiled (ok :insert-call (ok :insert-sym :unknown) kind)]
          (ok :insert-child dispatch :1 is-frob)
          (ok :insert-child dispatch :2 compiled))
        ;; Nothing is removed, and what is added is the two new nodes.
        (let [added (h.added-lines before (.. (ok :export root) "\n"))
              text (table.concat (or added []) "\n")]
          (assert added "the export changed lines it already had")
          (same 10 (length added))
          (each [_ needle (ipairs ["{:kind \"=\"" ":value \"frob\"}" "{:kind :call" ":name \"unknown\"}"])]
            (has text needle))))))]]
