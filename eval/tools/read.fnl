;; Reads a Fennel fragment, in the forms Al has, as an Al tree, so `alx`
;; can take new code as text. It grew from the test helper
;; al-bootstrap/tests/support/from-fennel.fnl and adds one form: `$123`
;; stands for the node already in the store with entity ID 123, read as
;; {:ref 123}. Al's symbols can't start with `$`, so no name is lost.
;;
;; It reads, and judges nothing: a form Al doesn't have reads as a call,
;; which the checker then refuses by name.
(local fennel (require :fennel))

(local operators {"+" 1 "-" 1 "*" 1 "/" 1 "//" 1 "%" 1 ".." 1 "=" 1 "not=" 1
                  "<" 1 ">" 1 "<=" 1 ">=" 1 "and" 1 "or" 1 "not" 1})
(local plain {"do" 1 "." 1 "set" 1 "if" 1})

(fn fail [message] (error message 0))

(var convert nil)

(fn convert-all [xs from]
  (fcollect [i (or from 1) (length xs)] (convert (. xs i))))

(fn name-of [s]
  (when (not (fennel.sym? s))
    (fail (.. "expected a name, not " (fennel.view s)
              ": Al binds plain names only, with no destructuring")))
  (tostring s))

(fn names-in [xs what]
  (when (not (fennel.sequence? xs))
    (fail (.. "expected " what " in [...], not " (fennel.view xs))))
  xs)

(fn list-form [x]
  (let [head (. x 1)
        h (or (and (fennel.sym? head) (tostring head)) "")]
    (if (and (= h "-") (= (length x) 3) (= (. x 2) -9223372036854775807) (= (. x 3) 1))
        {:kind :int :value math.mininteger}
        (. operators h) {:kind h :children (convert-all x 2)}
        (or (= h "length") (= h "#")) {:kind :length :children (convert-all x 2)}
        (. plain h) {:kind h :children (convert-all x 2)}
        (= h "fn")
        (let [named (fennel.sym? (. x 2))
              params (names-in (if named (. x 3) (. x 2)) "a fn's parameters")]
          {:kind :fn :name (if named (tostring (. x 2)) nil)
           :params (icollect [_ p (ipairs params)] (name-of p))
           :children (convert-all x (if named 4 3))})
        (= h "let")
        (let [b (names-in (. x 2) "a let's bindings") names [] children []]
          (for [i 1 (length b) 2]
            (table.insert names (name-of (. b i)))
            (table.insert children (convert (. b (+ i 1)))))
          (each [_ c (ipairs (convert-all x 3))] (table.insert children c))
          {:kind :let : names : children})
        (or (= h "local") (= h "var"))
        {:kind h :name (name-of (. x 2)) :children (convert-all x 3)}
        (= h "each")
        (let [b (names-in (. x 2) "an each's names and iterator") n (length b)]
          {:kind :each :names (fcollect [i 1 (- n 1)] (name-of (. b i)))
           :children [(convert (. b n)) (table.unpack (convert-all x 3))]})
        (= h "for")
        (let [b (names-in (. x 2) "a for's name, start, stop, and step")]
          (when (not= 4 (length b))
            (fail (.. "a for needs a name, a start, a stop, and a step, such as (for [i 1 n 1] ...), not "
                      (fennel.view b))))
          {:kind :for :name (name-of (. b 1))
           :children [(convert (. b 2)) (convert (. b 3)) (convert (. b 4)) (table.unpack (convert-all x 3))]})
        {:kind :call :children (convert-all x 1)})))

(set convert
     (fn [x]
       (if (= (type x) "string") {:kind :str :value x}
           (= (type x) "boolean") {:kind :bool :value x}
           (= (type x) "number")
           (do
             (when (not= (math.type x) "integer")
               (fail (.. "Al has no floats, so " x " can't be a literal")))
             {:kind :int :value x})
           (fennel.sym? x)
           (let [name (tostring x)
                 ref (name:match "^%$(%d+)$")]
             (if ref {:ref (tonumber ref)}
                 (= name "nil") {:kind :nil}
                 {:kind :sym : name}))
           (fennel.list? x) (list-form x)
           (fennel.sequence? x) {:kind :list :children (convert-all x 1)}
           (fennel.table? x)
           (let [keys (or (. (or (getmetatable x) {}) :keys) [])]
             {:kind :table :keys (icollect [_ k (ipairs keys)] k)
              :children (icollect [_ k (ipairs keys)] (convert (. x k)))})
           (fail (.. "can't read as Al: " (fennel.view x))))))

;; The Al tree for the one form in SOURCE.
(fn [source]
  (let [next-form (fennel.parser source)
        (ok first) (next-form)]
    (when (not ok) (fail "expected one Fennel form, and found none"))
    (when (next-form) (fail "expected one Fennel form, and found more; wrap several in (do ...)"))
    (convert first)))
