;; fennel --add-fennel-path DIR/al-bootstrap/?.fnl judge.fnl TEST.fnl [DROP]
;;
;; Runs one test file, a sequence of [name function] pairs, and prints
;; `fail FILE: NAME` for each test that raises an error, with the error on
;; stderr. DROP is a file of `FILE: NAME` lines naming tests to skip. A
;; file that doesn't load, or whose value isn't a sequence of pairs, counts
;; as one failed test named `(load)`. The last line is `done FILE`, so that
;; a run cut short shows.
(local fennel (require :fennel))

(local [path drop-path] arg)
(local file (path:match "[^/]*$"))

(local dropped
  (let [names {}]
    (when drop-path
      (each [line (io.lines drop-path)]
        (tset names line true)))
    names))

(fn fail [name err]
  (print (.. "fail " file ": " name))
  (io.stderr:write (.. file ": " name ": " (tostring err) "\n")))

(fn run-all [tests]
  (assert (= (type tests) "table") (.. "expected a sequence of tests, got " (type tests)))
  (each [i pair (ipairs tests)]
    (assert (and (= (type pair) "table") (= (type (. pair 1)) "string")
                 (= (type (. pair 2)) "function"))
            (.. "test " i " isn't a [name function] pair")))
  (each [_ [name test] (ipairs tests)]
    (when (not (. dropped (.. file ": " name)))
      (case (xpcall test debug.traceback)
        (false err) (fail name err)))))

(case (xpcall #(run-all (fennel.dofile path)) debug.traceback)
  (false err) (fail "(load)" err))
(print (.. "done " file))
