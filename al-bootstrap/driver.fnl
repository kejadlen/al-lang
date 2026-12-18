;; fennel driver.fnl COMPILER.fnl TREE.fnl
;;
;; Loads a compiled Al compiler (a module whose value is its compile
;; function) and a tree from `al export`, and prints the compiler's output.
(local fennel (require :fennel))
(let [[compiler-path tree-path] arg
      compile (fennel.dofile compiler-path)
      tree (fennel.dofile tree-path)]
  (print (compile tree)))
