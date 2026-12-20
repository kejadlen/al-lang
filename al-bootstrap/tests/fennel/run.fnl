;; fennel --add-fennel-path al-bootstrap/?.fnl run.fnl TEST.fnl...
;;
;; Runs Fennel tests of the Al programs. A test file's value is a sequence
;; of [name function] pairs; a test fails when its function raises an
;; error. Prints a line per failure and a count, and exits 1 when any
;; failed. `al-bootstrap/tests/fennel.rs` runs it under `cargo test`.
(local fennel (require :fennel))

(var failed 0)
(var passed 0)
(each [_ path (ipairs arg)]
  (each [_ [name test] (ipairs (fennel.dofile path))]
    (case (xpcall test debug.traceback)
      true (set passed (+ passed 1))
      (false err) (do
                    (set failed (+ failed 1))
                    (io.stderr:write (.. path ": " name ": " (tostring err) "\n"))))))
(print (.. passed " passed, " failed " failed"))
(os.exit (if (= 0 failed) 0 1))
