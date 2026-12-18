;; fennel run-examples.fnl COMPILER.fnl EXAMPLES.fnl
;;
;; Compiles each example in EXAMPLES (see examples.fnl) with a compiled Al
;; compiler, runs it, and checks its value or its error. Prints a line per
;; wrong example to stderr and exits 1 if there are any; otherwise prints
;; how many passed.
(local fennel (require :fennel))

(fn show [s]
  (fennel.view s {:escape-newlines? true}))

(fn run [compile example]
  "The example's value as `tostring` prints it, or nil and why it failed,
  and the Fennel it compiled to."
  (case (pcall compile example.program)
    (false err) (values nil (.. "the compiler failed on it: " (tostring err)))
    (true source)
    (case (pcall fennel.eval source {:filename example.name})
      (false err) (values nil (tostring err) source)
      (true value)
      (if (= nil example.apply-to)
          (values (tostring value) nil source)
          (case (pcall value example.apply-to)
            (false err) (values nil (tostring err) source)
            (true applied) (values (tostring applied) nil source))))))

(fn check [compile example]
  "nil if the example passes, or what's wrong with it."
  (let [(value err source) (run compile example)
        compiled (if source (.. "\n    compiled to: " source) "")]
    (if example.fails
        (when (not (and err (err:find example.fails 1 true)))
          (.. "expected an error containing " (show example.fails) ", got "
              (if err (.. "the error " (show err)) (.. "the value " (show value)))
              compiled))
        (not= value example.value)
        (.. "expected " (show example.value) ", got "
            (if err (.. "the error " (show err)) (show value))
            compiled))))

(let [[compiler-path examples-path] arg
      compile (fennel.dofile compiler-path)
      examples (fennel.dofile examples-path)
      failures (icollect [_ example (ipairs examples)]
                 (case (check compile example)
                   problem (.. "  " example.name ": " problem)))]
  (if (= 0 (length failures))
      (print (.. "examples: " compiler-path " compiles all " (length examples)
                 " examples to the right values"))
      (do
        (io.stderr:write (.. "examples: " compiler-path " compiles "
                             (length failures) " of the " (length examples)
                             " examples wrong:\n"
                             (table.concat failures "\n") "\n"))
        (os.exit 1))))
