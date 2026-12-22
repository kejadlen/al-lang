;; Tests of reading a for loop that has no step.
(local h (require :tests.support.harness))
(local tree (require :tests.support.from-fennel))
(local {: same} h)

[["a for with no step reads as a step of 1"
  #(same (tree "(for [i 1 3 1] (print i))") (tree "(for [i 1 3] (print i))"))]
 ["a for with a step other than 1 keeps it"
  #(same {:kind :int :value 2} (. (tree "(for [i 1 9 2] (print i))") :children 3))]]
