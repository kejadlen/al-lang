;; fennel --add-fennel-path al-bootstrap/?.fnl eval/from-fennel.fnl FILE.fnl
;;
;; Prints the Fennel program in FILE, in the forms Al has, as an Al tree in
;; export form on one line, for `al import -` to read. A program is one
;; form, so a file with more is refused.
(local fennel (require :fennel))
(local from-fennel (require :tests.support.from-fennel))
(local export (require :export))

(let [f (assert (io.open (. arg 1) "rb"))
      source (f:read "a")
      next-form (fennel.parser source)]
  (f:close)
  (next-form)
  (when (next-form)
    (io.stderr:write "error: " (. arg 1) " has more than one top-level form; an Al program is one form\n")
    (os.exit 1))
  (print (export (from-fennel source))))
