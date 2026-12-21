;; fennel --add-fennel-path al-bootstrap/?.fnl eval/from-fennel.fnl FILE.fnl
;;
;; Prints the Fennel program in FILE, in the forms Al has, as an Al tree in
;; export form on one line, for `al import -` to read.
(local from-fennel (require :tests.support.from-fennel))
(local export (require :export))

(let [f (assert (io.open (. arg 1) "rb"))
      source (f:read "a")]
  (f:close)
  (print (export (from-fennel source))))
