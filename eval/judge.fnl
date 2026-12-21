;; fennel --add-fennel-path DIR/al-bootstrap/?.fnl judge.fnl TEST.fnl [DROP]
;;
;; Runs one test file, a sequence of [name function] pairs, and prints
;; `fail FILE: NAME` for each test that raises an error, with the error on
;; stderr. DROP is a file of `FILE: NAME` lines naming tests to skip. A
;; file that doesn't load counts as one failed test named `(load)`.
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

(case (xpcall #(fennel.dofile path) debug.traceback)
  (true tests) (each [_ [name test] (ipairs tests)]
                 (when (not (. dropped (.. file ": " name)))
                   (case (xpcall test debug.traceback)
                     (false err) (fail name err))))
  (false err) (fail "(load)" err))
