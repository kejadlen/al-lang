;; fennel --add-fennel-path al-bootstrap/?.fnl al-bootstrap/tests/run.fnl [TEST.fnl...]
;;
;; Runs the tests of al, `just test`. A test file's value is a sequence of
;; [name function] pairs; a test fails when its function raises an error.
;; Given one file, it runs that file's tests here, printing a line per
;; failure and a count. Given several, or none, which means every test file
;; in this directory, it runs each in its own `fennel` process, all at
;; once, then prints their output and the total. It exits 1 when any test
;; failed.
(local fennel (require :fennel))

(fn quote-arg [s] (.. "'" (pick-values 1 (string.gsub s "'" "'\\''")) "'"))

(local here (or (: (. arg 0) :match "^(.*)/[^/]*$") "."))

(fn run-here [path]
  (var failed 0)
  (var passed 0)
  (each [_ [name test] (ipairs (fennel.dofile path))]
    (case (xpcall test debug.traceback)
      true (set passed (+ passed 1))
      (false err) (do
                    (set failed (+ failed 1))
                    (io.stderr:write (.. path ": " name ": " (tostring err) "\n")))))
  (print (.. passed " passed, " failed " failed"))
  failed)

(fn test-files []
  (let [p (io.popen (.. "ls " (quote-arg here) "/*.fnl"))
        files (icollect [line (p:lines)]
                (when (not= (line:match "[^/]*$") "run.fnl") line))]
    (p:close)
    files))

(fn run-each [files]
  (let [path (.. here "/../?.fnl")
        running (icollect [_ file (ipairs files)]
                  [file (io.popen (.. "fennel --add-fennel-path " (quote-arg path) " "
                                      (quote-arg (. arg 0)) " " (quote-arg file) " 2>&1"))])]
    (var passed 0)
    (var failed 0)
    (each [_ [file p] (ipairs running)]
      (let [out (p:read "a")
            (_ _ code) (p:close)
            (got-passed got-failed) (out:match "(%d+) passed, (%d+) failed\n?$")]
        (io.write (.. (file:match "[^/]*$") ": " (or (out:match "([^\n]*)\n?$") "") "\n"))
        (when (or (not= 0 code) (not got-passed) (not= "0" got-failed))
          (io.write out))
        (set passed (+ passed (or (tonumber got-passed) 0)))
        (set failed (+ failed (if got-failed (tonumber got-failed) 1)))))
    (print (.. passed " passed, " failed " failed"))
    failed))

(let [files (if (= 0 (length arg)) (test-files) [(table.unpack arg)])
      failed (if (= 1 (length files)) (run-here (. files 1)) (run-each files))]
  (os.exit (if (= 0 failed) 0 1)))
