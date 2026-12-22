{:kind :do
 :children [{:kind :fn
             :name "string->fennel"
             :params ["s"]
             :children [{:kind :let
                         :names ["escaped"]
                         :children [; escaped
                                    {:kind :call
                                     :children [{:kind :sym
                                                 :name "string.gsub"}
                                                {:kind :sym :name "s"}
                                                {:kind :str :value "[%c\"\\]"}
                                                {:kind :fn
                                                 :params ["c"]
                                                 :children [{:kind :if
                                                             :children [{:kind "="
                                                                         :children [{:kind :sym
                                                                                     :name "c"}
                                                                                    {:kind :str
                                                                                     :value "\""}]}
                                                                        {:kind :str
                                                                         :value "\\\""}
                                                                        {:kind "="
                                                                         :children [{:kind :sym
                                                                                     :name "c"}
                                                                                    {:kind :str
                                                                                     :value "\\"}]}
                                                                        {:kind :str
                                                                         :value "\\\\"}
                                                                        {:kind "="
                                                                         :children [{:kind :sym
                                                                                     :name "c"}
                                                                                    {:kind :str
                                                                                     :value "\n"}]}
                                                                        {:kind :str
                                                                         :value "\\n"}
                                                                        {:kind "="
                                                                         :children [{:kind :sym
                                                                                     :name "c"}
                                                                                    {:kind :str
                                                                                     :value "\t"}]}
                                                                        {:kind :str
                                                                         :value "\\t"}
                                                                        ; else
                                                                        {:kind :call
                                                                         :children [{:kind :sym
                                                                                     :name "string.format"}
                                                                                    {:kind :str
                                                                                     :value "\\%03d"}
                                                                                    {:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "string.byte"}
                                                                                                {:kind :sym
                                                                                                 :name "c"}]}]}]}]}]}
                                    ; in
                                    {:kind ".."
                                     :children [{:kind :str :value "\""}
                                                {:kind :sym :name "escaped"}
                                                {:kind :str :value "\""}]}]}]}
            {:kind :local
             :name "fixed-kinds"
             :children [{:kind :table
                         :keys ["int"
                                "bool"
                                "str"
                                "nil"
                                "sym"
                                "if"
                                "call"
                                "list"
                                "length"
                                "fn"
                                "let"
                                "do"
                                "local"
                                "var"
                                "set"
                                "each"
                                "for"
                                "while"
                                "table"
                                "."]
                         :children [; "int"
                                    {:kind :bool :value true}
                                    ; "bool"
                                    {:kind :bool :value true}
                                    ; "str"
                                    {:kind :bool :value true}
                                    ; "nil"
                                    {:kind :bool :value true}
                                    ; "sym"
                                    {:kind :bool :value true}
                                    ; "if"
                                    {:kind :bool :value true}
                                    ; "call"
                                    {:kind :bool :value true}
                                    ; "list"
                                    {:kind :bool :value true}
                                    ; "length"
                                    {:kind :bool :value true}
                                    ; "fn"
                                    {:kind :bool :value true}
                                    ; "let"
                                    {:kind :bool :value true}
                                    ; "do"
                                    {:kind :bool :value true}
                                    ; "local"
                                    {:kind :bool :value true}
                                    ; "var"
                                    {:kind :bool :value true}
                                    ; "set"
                                    {:kind :bool :value true}
                                    ; "each"
                                    {:kind :bool :value true}
                                    ; "for"
                                    {:kind :bool :value true}
                                    ; "while"
                                    {:kind :bool :value true}
                                    ; "table"
                                    {:kind :bool :value true}
                                    ; "."
                                    {:kind :bool :value true}]}]}
            {:kind :local
             :name "operators"
             :children [{:kind :table
                         :keys ["+"
                                "-"
                                "*"
                                "/"
                                "//"
                                "%"
                                ".."
                                "="
                                "not="
                                "<"
                                ">"
                                "<="
                                ">="
                                "and"
                                "or"
                                "not"
                                "band"
                                "bor"
                                "bxor"
                                "bnot"
                                "lshift"
                                "rshift"]
                         :children [; "+"
                                    {:kind :bool :value true}
                                    ; "-"
                                    {:kind :bool :value true}
                                    ; "*"
                                    {:kind :bool :value true}
                                    ; "/"
                                    {:kind :bool :value true}
                                    ; "//"
                                    {:kind :bool :value true}
                                    ; "%"
                                    {:kind :bool :value true}
                                    ; ".."
                                    {:kind :bool :value true}
                                    ; "="
                                    {:kind :bool :value true}
                                    ; "not="
                                    {:kind :bool :value true}
                                    ; "<"
                                    {:kind :bool :value true}
                                    ; ">"
                                    {:kind :bool :value true}
                                    ; "<="
                                    {:kind :bool :value true}
                                    ; ">="
                                    {:kind :bool :value true}
                                    ; "and"
                                    {:kind :bool :value true}
                                    ; "or"
                                    {:kind :bool :value true}
                                    ; "not"
                                    {:kind :bool :value true}
                                    ; "band"
                                    {:kind :bool :value true}
                                    ; "bor"
                                    {:kind :bool :value true}
                                    ; "bxor"
                                    {:kind :bool :value true}
                                    ; "bnot"
                                    {:kind :bool :value true}
                                    ; "lshift"
                                    {:kind :bool :value true}
                                    ; "rshift"
                                    {:kind :bool :value true}]}]}
            {:kind :local
             :name "variadic-kinds"
             :children [{:kind :str
                         :value "list, call, if, fn, let, do, each, for, while, table, and `.` nodes and Fennel operators (other kinds have a fixed number of children)"}]}
            {:kind :fn
             :name "article"
             :params ["kind"]
             :children [{:kind :if
                         :children [{:kind :call
                                     :children [{:kind :sym
                                                 :name "string.find"}
                                                {:kind :sym :name "kind"}
                                                {:kind :str :value "^[aeiou]"}]}
                                    {:kind :str :value "an"}
                                    ; else
                                    {:kind :str :value "a"}]}]}
            {:kind :fn
             :name "a-kind"
             :params ["kind"]
             :children [{:kind ".."
                         :children [{:kind :call
                                     :children [{:kind :sym :name "article"}
                                                {:kind :sym :name "kind"}]}
                                    {:kind :str :value " `"}
                                    {:kind :sym :name "kind"}
                                    {:kind :str :value "`"}]}]}
            {:kind :fn
             :name "wrong-kind"
             :params ["node" "command" "expected"]
             :children [{:kind :table
                         :keys ["error"]
                         :children [; "error"
                                    {:kind ".."
                                     :children [{:kind :str :value "entity "}
                                                {:kind :sym :name "node.id"}
                                                {:kind :str :value " is "}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "a-kind"}
                                                            {:kind :sym
                                                             :name "node.kind"}]}
                                                {:kind :str :value " node; "}
                                                {:kind :sym :name "command"}
                                                {:kind :str
                                                 :value " works on "}
                                                {:kind :sym :name "expected"}]}]}]}
            {:kind :fn
             :name "bad-position"
             :params ["node" "position" "command" "allowed"]
             :children [{:kind :table
                         :keys ["error"]
                         :children [; "error"
                                    {:kind ".."
                                     :children [{:kind :str :value "entity "}
                                                {:kind :sym :name "node.id"}
                                                {:kind :str :value " ("}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "a-kind"}
                                                            {:kind :sym
                                                             :name "node.kind"}]}
                                                {:kind :str
                                                 :value " node) has no position "}
                                                {:kind :sym :name "position"}
                                                {:kind :str :value " for "}
                                                {:kind :sym :name "command"}
                                                {:kind :str :value ": "}
                                                {:kind :sym :name "allowed"}]}]}]}
            {:kind :fn
             :name "copy"
             :params ["node"]
             :children [{:kind :let
                         :names ["out"]
                         :children [; out
                                    {:kind :table :keys [] :children []}
                                    ; in
                                    {:kind :each
                                     :names ["k" "v"]
                                     :children [{:kind :call
                                                 :children [{:kind :sym
                                                             :name "pairs"}
                                                            {:kind :sym
                                                             :name "node"}]}
                                                {:kind :set
                                                 :children [{:kind "."
                                                             :children [{:kind :sym
                                                                         :name "out"}
                                                                        {:kind :sym
                                                                         :name "k"}]}
                                                            {:kind :sym
                                                             :name "v"}]}]}
                                    {:kind :sym :name "out"}]}]}
            {:kind :fn
             :name "copy-list"
             :params ["xs"]
             :children [{:kind :let
                         :names ["out"]
                         :children [; out
                                    {:kind :list :children []}
                                    ; in
                                    {:kind :each
                                     :names ["_" "x"]
                                     :children [{:kind :call
                                                 :children [{:kind :sym
                                                             :name "ipairs"}
                                                            {:kind :sym
                                                             :name "xs"}]}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "table.insert"}
                                                            {:kind :sym
                                                             :name "out"}
                                                            {:kind :sym
                                                             :name "x"}]}]}
                                    {:kind :sym :name "out"}]}]}
            {:kind :fn
             :name "run"
             :params ["start" "len" "what" "field"]
             :children [{:kind :table
                         :keys ["start" "len" "what" "field"]
                         :children [; "start"
                                    {:kind :sym :name "start"}
                                    ; "len"
                                    {:kind :sym :name "len"}
                                    ; "what"
                                    {:kind :sym :name "what"}
                                    ; "field"
                                    {:kind :sym :name "field"}]}]}
            {:kind :fn
             :name "runs"
             :params ["node"]
             :children [{:kind :let
                         :names ["kind" "len"]
                         :children [; kind
                                    {:kind :sym :name "node.kind"}
                                    ; len
                                    {:kind :length
                                     :children [{:kind :or
                                                 :children [{:kind :sym
                                                             :name "node.children"}
                                                            {:kind :list
                                                             :children []}]}]}
                                    ; in
                                    {:kind :if
                                     :children [{:kind "="
                                                 :children [{:kind :sym
                                                             :name "kind"}
                                                            {:kind :str
                                                             :value "list"}]}
                                                {:kind :list
                                                 :children [{:kind :call
                                                             :children [{:kind :sym
                                                                         :name "run"}
                                                                        {:kind :int
                                                                         :value 1}
                                                                        {:kind :sym
                                                                         :name "len"}
                                                                        {:kind :str
                                                                         :value "elements"}]}]}
                                                {:kind "="
                                                 :children [{:kind :sym
                                                             :name "kind"}
                                                            {:kind :str
                                                             :value "call"}]}
                                                {:kind :list
                                                 :children [{:kind :call
                                                             :children [{:kind :sym
                                                                         :name "run"}
                                                                        {:kind :int
                                                                         :value 2}
                                                                        {:kind :-
                                                                         :children [{:kind :sym
                                                                                     :name "len"}
                                                                                    {:kind :int
                                                                                     :value 1}]}
                                                                        {:kind :str
                                                                         :value "arguments"}]}]}
                                                {:kind "="
                                                 :children [{:kind :sym
                                                             :name "kind"}
                                                            {:kind :str
                                                             :value "if"}]}
                                                {:kind :list
                                                 :children [{:kind :call
                                                             :children [{:kind :sym
                                                                         :name "run"}
                                                                        {:kind :int
                                                                         :value 1}
                                                                        {:kind :sym
                                                                         :name "len"}
                                                                        {:kind :str
                                                                         :value "children"}]}]}
                                                {:kind "="
                                                 :children [{:kind :sym
                                                             :name "kind"}
                                                            {:kind :str
                                                             :value "let"}]}
                                                {:kind :let
                                                 :names ["n"]
                                                 :children [; n
                                                            {:kind :length
                                                             :children [{:kind :sym
                                                                         :name "node.names"}]}
                                                            ; in
                                                            {:kind :list
                                                             :children [{:kind :call
                                                                         :children [{:kind :sym
                                                                                     :name "run"}
                                                                                    {:kind :int
                                                                                     :value 1}
                                                                                    {:kind :sym
                                                                                     :name "n"}
                                                                                    {:kind :str
                                                                                     :value "bindings"}
                                                                                    {:kind :str
                                                                                     :value "names"}]}
                                                                        {:kind :call
                                                                         :children [{:kind :sym
                                                                                     :name "run"}
                                                                                    {:kind "+"
                                                                                     :children [{:kind :sym
                                                                                                 :name "n"}
                                                                                                {:kind :int
                                                                                                 :value 1}]}
                                                                                    {:kind :-
                                                                                     :children [{:kind :sym
                                                                                                 :name "len"}
                                                                                                {:kind :sym
                                                                                                 :name "n"}]}
                                                                                    {:kind :str
                                                                                     :value "body expressions"}]}]}]}
                                                {:kind :or
                                                 :children [{:kind "="
                                                             :children [{:kind :sym
                                                                         :name "kind"}
                                                                        {:kind :str
                                                                         :value "fn"}]}
                                                            {:kind "="
                                                             :children [{:kind :sym
                                                                         :name "kind"}
                                                                        {:kind :str
                                                                         :value "do"}]}]}
                                                {:kind :list
                                                 :children [{:kind :call
                                                             :children [{:kind :sym
                                                                         :name "run"}
                                                                        {:kind :int
                                                                         :value 1}
                                                                        {:kind :sym
                                                                         :name "len"}
                                                                        {:kind :str
                                                                         :value "body expressions"}]}]}
                                                {:kind :or
                                                 :children [{:kind "="
                                                             :children [{:kind :sym
                                                                         :name "kind"}
                                                                        {:kind :str
                                                                         :value "each"}]}
                                                            {:kind "="
                                                             :children [{:kind :sym
                                                                         :name "kind"}
                                                                        {:kind :str
                                                                         :value "while"}]}]}
                                                {:kind :list
                                                 :children [{:kind :call
                                                             :children [{:kind :sym
                                                                         :name "run"}
                                                                        {:kind :int
                                                                         :value 2}
                                                                        {:kind :-
                                                                         :children [{:kind :sym
                                                                                     :name "len"}
                                                                                    {:kind :int
                                                                                     :value 1}]}
                                                                        {:kind :str
                                                                         :value "body expressions"}]}]}
                                                {:kind "="
                                                 :children [{:kind :sym
                                                             :name "kind"}
                                                            {:kind :str
                                                             :value "for"}]}
                                                {:kind :list
                                                 :children [{:kind :call
                                                             :children [{:kind :sym
                                                                         :name "run"}
                                                                        {:kind :int
                                                                         :value 4}
                                                                        {:kind :-
                                                                         :children [{:kind :sym
                                                                                     :name "len"}
                                                                                    {:kind :int
                                                                                     :value 3}]}
                                                                        {:kind :str
                                                                         :value "body expressions"}]}]}
                                                {:kind "="
                                                 :children [{:kind :sym
                                                             :name "kind"}
                                                            {:kind :str
                                                             :value "table"}]}
                                                {:kind :list
                                                 :children [{:kind :call
                                                             :children [{:kind :sym
                                                                         :name "run"}
                                                                        {:kind :int
                                                                         :value 1}
                                                                        {:kind :sym
                                                                         :name "len"}
                                                                        {:kind :str
                                                                         :value "entries"}
                                                                        {:kind :str
                                                                         :value "keys"}]}]}
                                                {:kind "="
                                                 :children [{:kind :sym
                                                             :name "kind"}
                                                            {:kind :str
                                                             :value "."}]}
                                                {:kind :list
                                                 :children [{:kind :call
                                                             :children [{:kind :sym
                                                                         :name "run"}
                                                                        {:kind :int
                                                                         :value 2}
                                                                        {:kind :-
                                                                         :children [{:kind :sym
                                                                                     :name "len"}
                                                                                    {:kind :int
                                                                                     :value 1}]}
                                                                        {:kind :str
                                                                         :value "keys"}]}]}
                                                {:kind "."
                                                 :children [{:kind :sym
                                                             :name "fixed-kinds"}
                                                            {:kind :sym
                                                             :name "kind"}]}
                                                {:kind :list :children []}
                                                ; else
                                                {:kind :list
                                                 :children [{:kind :call
                                                             :children [{:kind :sym
                                                                         :name "run"}
                                                                        {:kind :int
                                                                         :value 1}
                                                                        {:kind :sym
                                                                         :name "len"}
                                                                        {:kind :str
                                                                         :value "operands"}]}]}]}]}]}
            {:kind :fn
             :name "fits?"
             :params ["r" "position" "last"]
             :children [{:kind :and
                         :children [{:kind ">="
                                     :children [{:kind :sym :name "position"}
                                                {:kind :sym :name "r.start"}]}
                                    {:kind "<="
                                     :children [{:kind :sym :name "position"}
                                                {:kind "+"
                                                 :children [{:kind :sym
                                                             :name "r.start"}
                                                            {:kind :sym
                                                             :name "r.len"}
                                                            {:kind :sym
                                                             :name "last"}]}]}]}]}
            {:kind :fn
             :name "set-child"
             :params ["node" "position" "child"]
             :children [{:kind :let
                         :names ["n"]
                         :children [; n
                                    {:kind :length
                                     :children [{:kind :or
                                                 :children [{:kind :sym
                                                             :name "node.children"}
                                                            {:kind :list
                                                             :children []}]}]}
                                    ; in
                                    {:kind :if
                                     :children [{:kind :or
                                                 :children [{:kind "<"
                                                             :children [{:kind :sym
                                                                         :name "position"}
                                                                        {:kind :int
                                                                         :value 1}]}
                                                            {:kind ">"
                                                             :children [{:kind :sym
                                                                         :name "position"}
                                                                        {:kind :sym
                                                                         :name "n"}]}]}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "bad-position"}
                                                            {:kind :sym
                                                             :name "node"}
                                                            {:kind :sym
                                                             :name "position"}
                                                            {:kind :str
                                                             :value "set-child"}
                                                            {:kind :if
                                                             :children [{:kind "="
                                                                         :children [{:kind :sym
                                                                                     :name "n"}
                                                                                    {:kind :int
                                                                                     :value 0}]}
                                                                        {:kind :str
                                                                         :value "it has no children"}
                                                                        ; else
                                                                        {:kind ".."
                                                                         :children [{:kind :str
                                                                                     :value "its children are at positions 1 to "}
                                                                                    {:kind :sym
                                                                                     :name "n"}]}]}]}
                                                ; else
                                                {:kind :let
                                                 :names ["out" "children"]
                                                 :children [; out
                                                            {:kind :call
                                                             :children [{:kind :sym
                                                                         :name "copy"}
                                                                        {:kind :sym
                                                                         :name "node"}]}
                                                            ; children
                                                            {:kind :call
                                                             :children [{:kind :sym
                                                                         :name "copy-list"}
                                                                        {:kind :sym
                                                                         :name "node.children"}]}
                                                            ; in
                                                            {:kind :set
                                                             :children [{:kind "."
                                                                         :children [{:kind :sym
                                                                                     :name "children"}
                                                                                    {:kind :sym
                                                                                     :name "position"}]}
                                                                        {:kind :sym
                                                                         :name "child"}]}
                                                            {:kind :set
                                                             :children [{:kind :sym
                                                                         :name "out.children"}
                                                                        {:kind :sym
                                                                         :name "children"}]}
                                                            {:kind :table
                                                             :keys ["node"]
                                                             :children [; "node"
                                                                        {:kind :sym
                                                                         :name "out"}]}]}]}]}]}
            {:kind :fn
             :name "insert-child"
             :params ["node" "position" "child" "name"]
             :children [{:kind :let
                         :names ["all" "named" "candidates"]
                         :children [; all
                                    {:kind :call
                                     :children [{:kind :sym :name "runs"}
                                                {:kind :sym :name "node"}]}
                                    ; named
                                    {:kind "not="
                                     :children [{:kind :nil}
                                                {:kind :sym :name "name"}]}
                                    ; candidates
                                    {:kind :list :children []}
                                    ; in
                                    {:kind :each
                                     :names ["_" "r"]
                                     :children [{:kind :call
                                                 :children [{:kind :sym
                                                             :name "ipairs"}
                                                            {:kind :sym
                                                             :name "all"}]}
                                                {:kind :if
                                                 :children [{:kind "="
                                                             :children [{:kind :sym
                                                                         :name "named"}
                                                                        {:kind "not="
                                                                         :children [{:kind :nil}
                                                                                    {:kind :sym
                                                                                     :name "r.field"}]}]}
                                                            {:kind :call
                                                             :children [{:kind :sym
                                                                         :name "table.insert"}
                                                                        {:kind :sym
                                                                         :name "candidates"}
                                                                        {:kind :sym
                                                                         :name "r"}]}]}]}
                                    {:kind :var
                                     :name "found"
                                     :children [{:kind :nil}]}
                                    {:kind :each
                                     :names ["_" "r"]
                                     :children [{:kind :call
                                                 :children [{:kind :sym
                                                             :name "ipairs"}
                                                            {:kind :sym
                                                             :name "candidates"}]}
                                                {:kind :if
                                                 :children [{:kind :and
                                                             :children [{:kind "="
                                                                         :children [{:kind :nil}
                                                                                    {:kind :sym
                                                                                     :name "found"}]}
                                                                        {:kind :call
                                                                         :children [{:kind :sym
                                                                                     :name "fits?"}
                                                                                    {:kind :sym
                                                                                     :name "r"}
                                                                                    {:kind :sym
                                                                                     :name "position"}
                                                                                    {:kind :int
                                                                                     :value 0}]}]}
                                                            {:kind :set
                                                             :children [{:kind :sym
                                                                         :name "found"}
                                                                        {:kind :sym
                                                                         :name "r"}]}]}]}
                                    {:kind :if
                                     :children [{:kind "="
                                                 :children [{:kind :int
                                                             :value 0}
                                                            {:kind :length
                                                             :children [{:kind :sym
                                                                         :name "all"}]}]}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "wrong-kind"}
                                                            {:kind :sym
                                                             :name "node"}
                                                            {:kind :str
                                                             :value "insert-child"}
                                                            {:kind :sym
                                                             :name "variadic-kinds"}]}
                                                {:kind "="
                                                 :children [{:kind :int
                                                             :value 0}
                                                            {:kind :length
                                                             :children [{:kind :sym
                                                                         :name "candidates"}]}]}
                                                {:kind :table
                                                 :keys ["error"]
                                                 :children [; "error"
                                                            {:kind :if
                                                             :children [{:kind :sym
                                                                         :name "named"}
                                                                        {:kind ".."
                                                                         :children [{:kind :str
                                                                                     :value "entity "}
                                                                                    {:kind :sym
                                                                                     :name "node.id"}
                                                                                    {:kind :str
                                                                                     :value " is "}
                                                                                    {:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "a-kind"}
                                                                                                {:kind :sym
                                                                                                 :name "node.kind"}]}
                                                                                    {:kind :str
                                                                                     :value " node, whose children have no names; drop --name"}]}
                                                                        ; else
                                                                        {:kind ".."
                                                                         :children [{:kind :str
                                                                                     :value "entity "}
                                                                                    {:kind :sym
                                                                                     :name "node.id"}
                                                                                    {:kind :str
                                                                                     :value " is "}
                                                                                    {:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "a-kind"}
                                                                                                {:kind :sym
                                                                                                 :name "node.kind"}]}
                                                                                    {:kind :str
                                                                                     :value " node, so the new "}
                                                                                    {:kind :if
                                                                                     :children [{:kind "="
                                                                                                 :children [{:kind :sym
                                                                                                             :name "node.kind"}
                                                                                                            {:kind :str
                                                                                                             :value "table"}]}
                                                                                                {:kind :str
                                                                                                 :value "entry"}
                                                                                                ; else
                                                                                                {:kind :str
                                                                                                 :value "binding"}]}
                                                                                    {:kind :str
                                                                                     :value " needs a name (--name)"}]}]}]}
                                                {:kind "="
                                                 :children [{:kind :nil}
                                                            {:kind :sym
                                                             :name "found"}]}
                                                {:kind :let
                                                 :names ["allowed"]
                                                 :children [; allowed
                                                            {:kind :list
                                                             :children []}
                                                            ; in
                                                            {:kind :each
                                                             :names ["_" "r"]
                                                             :children [{:kind :call
                                                                         :children [{:kind :sym
                                                                                     :name "ipairs"}
                                                                                    {:kind :sym
                                                                                     :name "candidates"}]}
                                                                        {:kind :call
                                                                         :children [{:kind :sym
                                                                                     :name "table.insert"}
                                                                                    {:kind :sym
                                                                                     :name "allowed"}
                                                                                    {:kind ".."
                                                                                     :children [{:kind :str
                                                                                                 :value "use "}
                                                                                                {:kind :sym
                                                                                                 :name "r.start"}
                                                                                                {:kind :str
                                                                                                 :value " to "}
                                                                                                {:kind "+"
                                                                                                 :children [{:kind :sym
                                                                                                             :name "r.start"}
                                                                                                            {:kind :sym
                                                                                                             :name "r.len"}]}]}]}]}
                                                            {:kind :each
                                                             :names ["_" "r"]
                                                             :children [{:kind :call
                                                                         :children [{:kind :sym
                                                                                     :name "ipairs"}
                                                                                    {:kind :sym
                                                                                     :name "all"}]}
                                                                        {:kind :if
                                                                         :children [{:kind :and
                                                                                     :children [{:kind "not="
                                                                                                 :children [{:kind :sym
                                                                                                             :name "named"}
                                                                                                            {:kind "not="
                                                                                                             :children [{:kind :nil}
                                                                                                                        {:kind :sym
                                                                                                                         :name "r.field"}]}]}
                                                                                                {:kind :call
                                                                                                 :children [{:kind :sym
                                                                                                             :name "fits?"}
                                                                                                            {:kind :sym
                                                                                                             :name "r"}
                                                                                                            {:kind :sym
                                                                                                             :name "position"}
                                                                                                            {:kind :int
                                                                                                             :value 0}]}]}
                                                                                    {:kind :let
                                                                                     :names ["range"]
                                                                                     :children [; range
                                                                                                {:kind ".."
                                                                                                 :children [{:kind :sym
                                                                                                             :name "r.start"}
                                                                                                            {:kind :str
                                                                                                             :value " to "}
                                                                                                            {:kind "+"
                                                                                                             :children [{:kind :sym
                                                                                                                         :name "r.start"}
                                                                                                                        {:kind :sym
                                                                                                                         :name "r.len"}]}]}
                                                                                                ; in
                                                                                                {:kind :call
                                                                                                 :children [{:kind :sym
                                                                                                             :name "table.insert"}
                                                                                                            {:kind :sym
                                                                                                             :name "allowed"}
                                                                                                            {:kind :if
                                                                                                             :children [{:kind :sym
                                                                                                                         :name "named"}
                                                                                                                        {:kind ".."
                                                                                                                         :children [{:kind :str
                                                                                                                                     :value "or drop --name to add one of the "}
                                                                                                                                    {:kind :sym
                                                                                                                                     :name "r.what"}
                                                                                                                                    {:kind :str
                                                                                                                                     :value " at "}
                                                                                                                                    {:kind :sym
                                                                                                                                     :name "range"}]}
                                                                                                                        ; else
                                                                                                                        {:kind ".."
                                                                                                                         :children [{:kind :str
                                                                                                                                     :value "or give --name to add a binding at "}
                                                                                                                                    {:kind :sym
                                                                                                                                     :name "range"}]}]}]}]}]}]}
                                                            {:kind :call
                                                             :children [{:kind :sym
                                                                         :name "bad-position"}
                                                                        {:kind :sym
                                                                         :name "node"}
                                                                        {:kind :sym
                                                                         :name "position"}
                                                                        {:kind :str
                                                                         :value "insert-child"}
                                                                        {:kind :call
                                                                         :children [{:kind :sym
                                                                                     :name "table.concat"}
                                                                                    {:kind :sym
                                                                                     :name "allowed"}
                                                                                    {:kind :str
                                                                                     :value ", "}]}]}]}
                                                ; else
                                                {:kind :let
                                                 :names ["out" "children"]
                                                 :children [; out
                                                            {:kind :call
                                                             :children [{:kind :sym
                                                                         :name "copy"}
                                                                        {:kind :sym
                                                                         :name "node"}]}
                                                            ; children
                                                            {:kind :call
                                                             :children [{:kind :sym
                                                                         :name "copy-list"}
                                                                        {:kind :sym
                                                                         :name "node.children"}]}
                                                            ; in
                                                            {:kind :call
                                                             :children [{:kind :sym
                                                                         :name "table.insert"}
                                                                        {:kind :sym
                                                                         :name "children"}
                                                                        {:kind :sym
                                                                         :name "position"}
                                                                        {:kind :sym
                                                                         :name "child"}]}
                                                            {:kind :set
                                                             :children [{:kind :sym
                                                                         :name "out.children"}
                                                                        {:kind :sym
                                                                         :name "children"}]}
                                                            {:kind :if
                                                             :children [{:kind :sym
                                                                         :name "found.field"}
                                                                        {:kind :let
                                                                         :names ["names"]
                                                                         :children [; names
                                                                                    {:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "copy-list"}
                                                                                                {:kind "."
                                                                                                 :children [{:kind :sym
                                                                                                             :name "node"}
                                                                                                            {:kind :sym
                                                                                                             :name "found.field"}]}]}
                                                                                    ; in
                                                                                    {:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "table.insert"}
                                                                                                {:kind :sym
                                                                                                 :name "names"}
                                                                                                {:kind :sym
                                                                                                 :name "position"}
                                                                                                {:kind :sym
                                                                                                 :name "name"}]}
                                                                                    {:kind :set
                                                                                     :children [{:kind "."
                                                                                                 :children [{:kind :sym
                                                                                                             :name "out"}
                                                                                                            {:kind :sym
                                                                                                             :name "found.field"}]}
                                                                                                {:kind :sym
                                                                                                 :name "names"}]}]}]}
                                                            {:kind :table
                                                             :keys ["node"]
                                                             :children [; "node"
                                                                        {:kind :sym
                                                                         :name "out"}]}]}]}]}]}
            {:kind :fn
             :name "remove-child"
             :params ["node" "position"]
             :children [{:kind :let
                         :names ["all"]
                         :children [; all
                                    {:kind :call
                                     :children [{:kind :sym :name "runs"}
                                                {:kind :sym :name "node"}]}
                                    ; in
                                    {:kind :var
                                     :name "found"
                                     :children [{:kind :nil}]}
                                    {:kind :each
                                     :names ["_" "r"]
                                     :children [{:kind :call
                                                 :children [{:kind :sym
                                                             :name "ipairs"}
                                                            {:kind :sym
                                                             :name "all"}]}
                                                {:kind :if
                                                 :children [{:kind :and
                                                             :children [{:kind "="
                                                                         :children [{:kind :nil}
                                                                                    {:kind :sym
                                                                                     :name "found"}]}
                                                                        {:kind :call
                                                                         :children [{:kind :sym
                                                                                     :name "fits?"}
                                                                                    {:kind :sym
                                                                                     :name "r"}
                                                                                    {:kind :sym
                                                                                     :name "position"}
                                                                                    {:kind :int
                                                                                     :value -1}]}]}
                                                            {:kind :set
                                                             :children [{:kind :sym
                                                                         :name "found"}
                                                                        {:kind :sym
                                                                         :name "r"}]}]}]}
                                    {:kind :if
                                     :children [{:kind "="
                                                 :children [{:kind :int
                                                             :value 0}
                                                            {:kind :length
                                                             :children [{:kind :sym
                                                                         :name "all"}]}]}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "wrong-kind"}
                                                            {:kind :sym
                                                             :name "node"}
                                                            {:kind :str
                                                             :value "remove-child"}
                                                            {:kind :sym
                                                             :name "variadic-kinds"}]}
                                                {:kind "="
                                                 :children [{:kind :nil}
                                                            {:kind :sym
                                                             :name "found"}]}
                                                {:kind :let
                                                 :names ["allowed"]
                                                 :children [; allowed
                                                            {:kind :list
                                                             :children []}
                                                            ; in
                                                            {:kind :each
                                                             :names ["_" "r"]
                                                             :children [{:kind :call
                                                                         :children [{:kind :sym
                                                                                     :name "ipairs"}
                                                                                    {:kind :sym
                                                                                     :name "all"}]}
                                                                        {:kind :if
                                                                         :children [{:kind "<"
                                                                                     :children [{:kind :int
                                                                                                 :value 0}
                                                                                                {:kind :sym
                                                                                                 :name "r.len"}]}
                                                                                    {:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "table.insert"}
                                                                                                {:kind :sym
                                                                                                 :name "allowed"}
                                                                                                {:kind ".."
                                                                                                 :children [{:kind :str
                                                                                                             :value "use "}
                                                                                                            {:kind :sym
                                                                                                             :name "r.start"}
                                                                                                            {:kind :str
                                                                                                             :value " to "}
                                                                                                            {:kind "+"
                                                                                                             :children [{:kind :sym
                                                                                                                         :name "r.start"}
                                                                                                                        {:kind :sym
                                                                                                                         :name "r.len"}
                                                                                                                        {:kind :int
                                                                                                                         :value -1}]}]}]}]}]}
                                                            {:kind :call
                                                             :children [{:kind :sym
                                                                         :name "bad-position"}
                                                                        {:kind :sym
                                                                         :name "node"}
                                                                        {:kind :sym
                                                                         :name "position"}
                                                                        {:kind :str
                                                                         :value "remove-child"}
                                                                        {:kind :if
                                                                         :children [{:kind "="
                                                                                     :children [{:kind :int
                                                                                                 :value 0}
                                                                                                {:kind :length
                                                                                                 :children [{:kind :sym
                                                                                                             :name "allowed"}]}]}
                                                                                    {:kind :str
                                                                                     :value "it has nothing to remove"}
                                                                                    ; else
                                                                                    {:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "table.concat"}
                                                                                                {:kind :sym
                                                                                                 :name "allowed"}
                                                                                                {:kind :str
                                                                                                 :value ", or "}]}]}]}]}
                                                ; else
                                                {:kind :let
                                                 :names ["out" "children"]
                                                 :children [; out
                                                            {:kind :call
                                                             :children [{:kind :sym
                                                                         :name "copy"}
                                                                        {:kind :sym
                                                                         :name "node"}]}
                                                            ; children
                                                            {:kind :call
                                                             :children [{:kind :sym
                                                                         :name "copy-list"}
                                                                        {:kind :sym
                                                                         :name "node.children"}]}
                                                            ; in
                                                            {:kind :call
                                                             :children [{:kind :sym
                                                                         :name "table.remove"}
                                                                        {:kind :sym
                                                                         :name "children"}
                                                                        {:kind :sym
                                                                         :name "position"}]}
                                                            {:kind :set
                                                             :children [{:kind :sym
                                                                         :name "out.children"}
                                                                        {:kind :sym
                                                                         :name "children"}]}
                                                            {:kind :if
                                                             :children [{:kind :sym
                                                                         :name "found.field"}
                                                                        {:kind :let
                                                                         :names ["names"]
                                                                         :children [; names
                                                                                    {:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "copy-list"}
                                                                                                {:kind "."
                                                                                                 :children [{:kind :sym
                                                                                                             :name "node"}
                                                                                                            {:kind :sym
                                                                                                             :name "found.field"}]}]}
                                                                                    ; in
                                                                                    {:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "table.remove"}
                                                                                                {:kind :sym
                                                                                                 :name "names"}
                                                                                                {:kind :sym
                                                                                                 :name "position"}]}
                                                                                    {:kind :set
                                                                                     :children [{:kind "."
                                                                                                 :children [{:kind :sym
                                                                                                             :name "out"}
                                                                                                            {:kind :sym
                                                                                                             :name "found.field"}]}
                                                                                                {:kind :sym
                                                                                                 :name "names"}]}]}]}
                                                            {:kind :table
                                                             :keys ["node"]
                                                             :children [; "node"
                                                                        {:kind :sym
                                                                         :name "out"}]}]}]}]}]}
            {:kind :fn
             :name "swap-children"
             :params ["node" "i" "j"]
             :children [{:kind :let
                         :names ["n" "allowed"]
                         :children [; n
                                    {:kind :length
                                     :children [{:kind :or
                                                 :children [{:kind :sym
                                                             :name "node.children"}
                                                            {:kind :list
                                                             :children []}]}]}
                                    ; allowed
                                    {:kind :if
                                     :children [{:kind "="
                                                 :children [{:kind :sym
                                                             :name "n"}
                                                            {:kind :int
                                                             :value 0}]}
                                                {:kind :str
                                                 :value "it has no children"}
                                                ; else
                                                {:kind ".."
                                                 :children [{:kind :str
                                                             :value "its children are at positions 1 to "}
                                                            {:kind :sym
                                                             :name "n"}]}]}
                                    ; in
                                    {:kind :if
                                     :children [{:kind :or
                                                 :children [{:kind "<"
                                                             :children [{:kind :sym
                                                                         :name "i"}
                                                                        {:kind :int
                                                                         :value 1}]}
                                                            {:kind ">"
                                                             :children [{:kind :sym
                                                                         :name "i"}
                                                                        {:kind :sym
                                                                         :name "n"}]}]}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "bad-position"}
                                                            {:kind :sym
                                                             :name "node"}
                                                            {:kind :sym
                                                             :name "i"}
                                                            {:kind :str
                                                             :value "swap-children"}
                                                            {:kind :sym
                                                             :name "allowed"}]}
                                                {:kind :or
                                                 :children [{:kind "<"
                                                             :children [{:kind :sym
                                                                         :name "j"}
                                                                        {:kind :int
                                                                         :value 1}]}
                                                            {:kind ">"
                                                             :children [{:kind :sym
                                                                         :name "j"}
                                                                        {:kind :sym
                                                                         :name "n"}]}]}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "bad-position"}
                                                            {:kind :sym
                                                             :name "node"}
                                                            {:kind :sym
                                                             :name "j"}
                                                            {:kind :str
                                                             :value "swap-children"}
                                                            {:kind :sym
                                                             :name "allowed"}]}
                                                ; else
                                                {:kind :let
                                                 :names ["out" "children"]
                                                 :children [; out
                                                            {:kind :call
                                                             :children [{:kind :sym
                                                                         :name "copy"}
                                                                        {:kind :sym
                                                                         :name "node"}]}
                                                            ; children
                                                            {:kind :call
                                                             :children [{:kind :sym
                                                                         :name "copy-list"}
                                                                        {:kind :sym
                                                                         :name "node.children"}]}
                                                            ; in
                                                            {:kind :set
                                                             :children [{:kind "."
                                                                         :children [{:kind :sym
                                                                                     :name "children"}
                                                                                    {:kind :sym
                                                                                     :name "i"}]}
                                                                        {:kind "."
                                                                         :children [{:kind :sym
                                                                                     :name "node.children"}
                                                                                    {:kind :sym
                                                                                     :name "j"}]}]}
                                                            {:kind :set
                                                             :children [{:kind "."
                                                                         :children [{:kind :sym
                                                                                     :name "children"}
                                                                                    {:kind :sym
                                                                                     :name "j"}]}
                                                                        {:kind "."
                                                                         :children [{:kind :sym
                                                                                     :name "node.children"}
                                                                                    {:kind :sym
                                                                                     :name "i"}]}]}
                                                            {:kind :set
                                                             :children [{:kind :sym
                                                                         :name "out.children"}
                                                                        {:kind :sym
                                                                         :name "children"}]}
                                                            {:kind :table
                                                             :keys ["node"]
                                                             :children [; "node"
                                                                        {:kind :sym
                                                                         :name "out"}]}]}]}]}]}
            {:kind :fn
             :name "replace"
             :params ["node" "old" "child"]
             :children [{:kind :let
                         :names ["out" "children"]
                         :children [; out
                                    {:kind :call
                                     :children [{:kind :sym :name "copy"}
                                                {:kind :sym :name "node"}]}
                                    ; children
                                    {:kind :list :children []}
                                    ; in
                                    {:kind :each
                                     :names ["_" "c"]
                                     :children [{:kind :call
                                                 :children [{:kind :sym
                                                             :name "ipairs"}
                                                            {:kind :sym
                                                             :name "node.children"}]}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "table.insert"}
                                                            {:kind :sym
                                                             :name "children"}
                                                            {:kind :if
                                                             :children [{:kind "="
                                                                         :children [{:kind :sym
                                                                                     :name "c.id"}
                                                                                    {:kind :sym
                                                                                     :name "old"}]}
                                                                        {:kind :sym
                                                                         :name "child"}
                                                                        ; else
                                                                        {:kind :sym
                                                                         :name "c"}]}]}]}
                                    {:kind :set
                                     :children [{:kind :sym
                                                 :name "out.children"}
                                                {:kind :sym :name "children"}]}
                                    {:kind :table
                                     :keys ["node"]
                                     :children [; "node"
                                                {:kind :sym :name "out"}]}]}]}
            {:kind :fn
             :name "invalid-value"
             :params ["value" "kind" "expected"]
             :children [{:kind :table
                         :keys ["error"]
                         :children [; "error"
                                    {:kind ".."
                                     :children [{:kind :str
                                                 :value "invalid value "}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "string->fennel"}
                                                            {:kind :sym
                                                             :name "value"}]}
                                                {:kind :str :value " for "}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "a-kind"}
                                                            {:kind :sym
                                                             :name "kind"}]}
                                                {:kind :str
                                                 :value " node: expected "}
                                                {:kind :sym :name "expected"}]}]}]}
            {:kind :fn
             :name "set-value"
             :params ["node" "value"]
             :children [{:kind :let
                         :names ["kind" "out"]
                         :children [; kind
                                    {:kind :sym :name "node.kind"}
                                    ; out
                                    {:kind :call
                                     :children [{:kind :sym :name "copy"}
                                                {:kind :sym :name "node"}]}
                                    ; in
                                    {:kind :if
                                     :children [{:kind "="
                                                 :children [{:kind :sym
                                                             :name "kind"}
                                                            {:kind :str
                                                             :value "int"}]}
                                                {:kind :let
                                                 :names ["n"]
                                                 :children [; n
                                                            {:kind :if
                                                             :children [{:kind :call
                                                                         :children [{:kind :sym
                                                                                     :name "string.find"}
                                                                                    {:kind :sym
                                                                                     :name "value"}
                                                                                    {:kind :str
                                                                                     :value "^[-+]?%d+$"}]}
                                                                        {:kind :call
                                                                         :children [{:kind :sym
                                                                                     :name "math.tointeger"}
                                                                                    {:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "tonumber"}
                                                                                                {:kind :sym
                                                                                                 :name "value"}]}]}]}
                                                            ; in
                                                            {:kind :if
                                                             :children [{:kind :sym
                                                                         :name "n"}
                                                                        {:kind :do
                                                                         :children [{:kind :set
                                                                                     :children [{:kind :sym
                                                                                                 :name "out.value"}
                                                                                                {:kind :sym
                                                                                                 :name "n"}]}
                                                                                    {:kind :table
                                                                                     :keys ["node"]
                                                                                     :children [; "node"
                                                                                                {:kind :sym
                                                                                                 :name "out"}]}]}
                                                                        ; else
                                                                        {:kind :call
                                                                         :children [{:kind :sym
                                                                                     :name "invalid-value"}
                                                                                    {:kind :sym
                                                                                     :name "value"}
                                                                                    {:kind :sym
                                                                                     :name "kind"}
                                                                                    {:kind :str
                                                                                     :value "a 64-bit integer such as 5 or -7"}]}]}]}
                                                {:kind "="
                                                 :children [{:kind :sym
                                                             :name "kind"}
                                                            {:kind :str
                                                             :value "bool"}]}
                                                {:kind :if
                                                 :children [{:kind :or
                                                             :children [{:kind "="
                                                                         :children [{:kind :sym
                                                                                     :name "value"}
                                                                                    {:kind :str
                                                                                     :value "true"}]}
                                                                        {:kind "="
                                                                         :children [{:kind :sym
                                                                                     :name "value"}
                                                                                    {:kind :str
                                                                                     :value "false"}]}]}
                                                            {:kind :do
                                                             :children [{:kind :set
                                                                         :children [{:kind :sym
                                                                                     :name "out.value"}
                                                                                    {:kind "="
                                                                                     :children [{:kind :sym
                                                                                                 :name "value"}
                                                                                                {:kind :str
                                                                                                 :value "true"}]}]}
                                                                        {:kind :table
                                                                         :keys ["node"]
                                                                         :children [; "node"
                                                                                    {:kind :sym
                                                                                     :name "out"}]}]}
                                                            ; else
                                                            {:kind :call
                                                             :children [{:kind :sym
                                                                         :name "invalid-value"}
                                                                        {:kind :sym
                                                                         :name "value"}
                                                                        {:kind :sym
                                                                         :name "kind"}
                                                                        {:kind :str
                                                                         :value "true or false"}]}]}
                                                {:kind "="
                                                 :children [{:kind :sym
                                                             :name "kind"}
                                                            {:kind :str
                                                             :value "str"}]}
                                                {:kind :do
                                                 :children [{:kind :set
                                                             :children [{:kind :sym
                                                                         :name "out.value"}
                                                                        {:kind :sym
                                                                         :name "value"}]}
                                                            {:kind :table
                                                             :keys ["node"]
                                                             :children [; "node"
                                                                        {:kind :sym
                                                                         :name "out"}]}]}
                                                ; else
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "wrong-kind"}
                                                            {:kind :sym
                                                             :name "node"}
                                                            {:kind :str
                                                             :value "set-value"}
                                                            {:kind :str
                                                             :value "int, bool, and str nodes"}]}]}]}]}
            {:kind :fn
             :name "set-name"
             :params ["node" "name"]
             :children [{:kind :let
                         :names ["kind" "out"]
                         :children [; kind
                                    {:kind :sym :name "node.kind"}
                                    ; out
                                    {:kind :call
                                     :children [{:kind :sym :name "copy"}
                                                {:kind :sym :name "node"}]}
                                    ; in
                                    {:kind :if
                                     :children [{:kind :and
                                                 :children [{:kind "="
                                                             :children [{:kind :nil}
                                                                        {:kind :sym
                                                                         :name "name"}]}
                                                            {:kind "not="
                                                             :children [{:kind :sym
                                                                         :name "kind"}
                                                                        {:kind :str
                                                                         :value "fn"}]}]}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "wrong-kind"}
                                                            {:kind :sym
                                                             :name "node"}
                                                            {:kind :str
                                                             :value "set-name with no name"}
                                                            {:kind :str
                                                             :value "fn nodes, to make them anonymous"}]}
                                                {:kind :or
                                                 :children [{:kind "="
                                                             :children [{:kind :sym
                                                                         :name "kind"}
                                                                        {:kind :str
                                                                         :value "sym"}]}
                                                            {:kind "="
                                                             :children [{:kind :sym
                                                                         :name "kind"}
                                                                        {:kind :str
                                                                         :value "local"}]}
                                                            {:kind "="
                                                             :children [{:kind :sym
                                                                         :name "kind"}
                                                                        {:kind :str
                                                                         :value "var"}]}
                                                            {:kind "="
                                                             :children [{:kind :sym
                                                                         :name "kind"}
                                                                        {:kind :str
                                                                         :value "for"}]}
                                                            {:kind "="
                                                             :children [{:kind :sym
                                                                         :name "kind"}
                                                                        {:kind :str
                                                                         :value "fn"}]}]}
                                                {:kind :do
                                                 :children [{:kind :set
                                                             :children [{:kind :sym
                                                                         :name "out.name"}
                                                                        {:kind :sym
                                                                         :name "name"}]}
                                                            {:kind :table
                                                             :keys ["node"]
                                                             :children [; "node"
                                                                        {:kind :sym
                                                                         :name "out"}]}]}
                                                ; else
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "wrong-kind"}
                                                            {:kind :sym
                                                             :name "node"}
                                                            {:kind :str
                                                             :value "set-name"}
                                                            {:kind :str
                                                             :value "sym, local, var, for, and fn nodes (use set-params for parameters, set-names for let, each, and table, and set-value for a `.` node's str key)"}]}]}]}]}
            {:kind :fn
             :name "set-op"
             :params ["node" "op"]
             :children [{:kind :let
                         :names ["out"]
                         :children [; out
                                    {:kind :call
                                     :children [{:kind :sym :name "copy"}
                                                {:kind :sym :name "node"}]}
                                    ; in
                                    {:kind :if
                                     :children [{:kind "."
                                                 :children [{:kind :sym
                                                             :name "fixed-kinds"}
                                                            {:kind :sym
                                                             :name "node.kind"}]}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "wrong-kind"}
                                                            {:kind :sym
                                                             :name "node"}
                                                            {:kind :str
                                                             :value "set-op"}
                                                            {:kind :str
                                                             :value "Fennel operator nodes"}]}
                                                {:kind "="
                                                 :children [{:kind :sym
                                                             :name "op"}
                                                            {:kind :str
                                                             :value "length"}]}
                                                {:kind :table
                                                 :keys ["error"]
                                                 :children [; "error"
                                                            {:kind ".."
                                                             :children [{:kind :str
                                                                         :value "length is a node kind of its own, so `"}
                                                                        {:kind :sym
                                                                         :name "node.kind"}
                                                                        {:kind :str
                                                                         :value "` can't become it in place; build it with insert-length and replace entity "}
                                                                        {:kind :sym
                                                                         :name "node.id"}
                                                                        {:kind :str
                                                                         :value " with it"}]}]}
                                                {:kind :not
                                                 :children [{:kind "."
                                                             :children [{:kind :sym
                                                                         :name "operators"}
                                                                        {:kind :sym
                                                                         :name "op"}]}]}
                                                {:kind :table
                                                 :keys ["error"]
                                                 :children [; "error"
                                                            {:kind ".."
                                                             :children [{:kind :str
                                                                         :value "invalid operator: "}
                                                                        {:kind :sym
                                                                         :name "op"}
                                                                        {:kind :str
                                                                         :value " (expected +, -, *, /, //, %, .., =, not=, <, >, <=, >=, and, or, not, band, bor, bxor, bnot, lshift, or rshift (and length, the length kind))"}]}]}
                                                ; else
                                                {:kind :do
                                                 :children [{:kind :set
                                                             :children [{:kind :sym
                                                                         :name "out.kind"}
                                                                        {:kind :sym
                                                                         :name "op"}]}
                                                            {:kind :table
                                                             :keys ["node"]
                                                             :children [; "node"
                                                                        {:kind :sym
                                                                         :name "out"}]}]}]}]}]}
            {:kind :fn
             :name "set-params"
             :params ["node" "params"]
             :children [{:kind :let
                         :names ["out"]
                         :children [; out
                                    {:kind :call
                                     :children [{:kind :sym :name "copy"}
                                                {:kind :sym :name "node"}]}
                                    ; in
                                    {:kind :if
                                     :children [{:kind "="
                                                 :children [{:kind :sym
                                                             :name "node.kind"}
                                                            {:kind :str
                                                             :value "fn"}]}
                                                {:kind :do
                                                 :children [{:kind :set
                                                             :children [{:kind :sym
                                                                         :name "out.params"}
                                                                        {:kind :sym
                                                                         :name "params"}]}
                                                            {:kind :table
                                                             :keys ["node"]
                                                             :children [; "node"
                                                                        {:kind :sym
                                                                         :name "out"}]}]}
                                                ; else
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "wrong-kind"}
                                                            {:kind :sym
                                                             :name "node"}
                                                            {:kind :str
                                                             :value "set-params"}
                                                            {:kind :str
                                                             :value "fn nodes"}]}]}]}]}
            {:kind :fn
             :name "set-names"
             :params ["node" "names"]
             :children [{:kind :let
                         :names ["kind" "out" "field" "what" "expected"]
                         :children [; kind
                                    {:kind :sym :name "node.kind"}
                                    ; out
                                    {:kind :call
                                     :children [{:kind :sym :name "copy"}
                                                {:kind :sym :name "node"}]}
                                    ; field
                                    {:kind :if
                                     :children [{:kind "="
                                                 :children [{:kind :sym
                                                             :name "kind"}
                                                            {:kind :str
                                                             :value "table"}]}
                                                {:kind :str :value "keys"}
                                                ; else
                                                {:kind :str :value "names"}]}
                                    ; what
                                    {:kind :if
                                     :children [{:kind "="
                                                 :children [{:kind :sym
                                                             :name "kind"}
                                                            {:kind :str
                                                             :value "let"}]}
                                                {:kind :str :value "bindings"}
                                                {:kind "="
                                                 :children [{:kind :sym
                                                             :name "kind"}
                                                            {:kind :str
                                                             :value "table"}]}
                                                {:kind :str :value "entries"}]}
                                    ; expected
                                    {:kind :if
                                     :children [{:kind :sym :name "what"}
                                                {:kind :length
                                                 :children [{:kind "."
                                                             :children [{:kind :sym
                                                                         :name "node"}
                                                                        {:kind :sym
                                                                         :name "field"}]}]}]}
                                    ; in
                                    {:kind :if
                                     :children [{:kind :not
                                                 :children [{:kind :or
                                                             :children [{:kind "="
                                                                         :children [{:kind :sym
                                                                                     :name "kind"}
                                                                                    {:kind :str
                                                                                     :value "let"}]}
                                                                        {:kind "="
                                                                         :children [{:kind :sym
                                                                                     :name "kind"}
                                                                                    {:kind :str
                                                                                     :value "table"}]}
                                                                        {:kind "="
                                                                         :children [{:kind :sym
                                                                                     :name "kind"}
                                                                                    {:kind :str
                                                                                     :value "each"}]}]}]}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "wrong-kind"}
                                                            {:kind :sym
                                                             :name "node"}
                                                            {:kind :str
                                                             :value "set-names"}
                                                            {:kind :str
                                                             :value "let, each, and table nodes"}]}
                                                {:kind :and
                                                 :children [{:kind :sym
                                                             :name "expected"}
                                                            {:kind "not="
                                                             :children [{:kind :sym
                                                                         :name "expected"}
                                                                        {:kind :length
                                                                         :children [{:kind :sym
                                                                                     :name "names"}]}]}]}
                                                {:kind :table
                                                 :keys ["error"]
                                                 :children [; "error"
                                                            {:kind ".."
                                                             :children [{:kind :str
                                                                         :value "entity "}
                                                                        {:kind :sym
                                                                         :name "node.id"}
                                                                        {:kind :str
                                                                         :value " has "}
                                                                        {:kind :sym
                                                                         :name "expected"}
                                                                        {:kind :str
                                                                         :value " "}
                                                                        {:kind :sym
                                                                         :name "what"}
                                                                        {:kind :str
                                                                         :value ", but "}
                                                                        {:kind :length
                                                                         :children [{:kind :sym
                                                                                     :name "names"}]}
                                                                        {:kind :str
                                                                         :value " names were given; to add or remove one, use insert-child or remove-child"}]}]}
                                                ; else
                                                {:kind :do
                                                 :children [{:kind :set
                                                             :children [{:kind "."
                                                                         :children [{:kind :sym
                                                                                     :name "out"}
                                                                                    {:kind :sym
                                                                                     :name "field"}]}
                                                                        {:kind :sym
                                                                         :name "names"}]}
                                                            {:kind :table
                                                             :keys ["node"]
                                                             :children [; "node"
                                                                        {:kind :sym
                                                                         :name "out"}]}]}]}]}]}
            {:kind :fn
             :params ["request"]
             :children [{:kind :let
                         :names ["command" "node"]
                         :children [; command
                                    {:kind :sym :name "request.command"}
                                    ; node
                                    {:kind :sym :name "request.node"}
                                    ; in
                                    {:kind :if
                                     :children [{:kind "="
                                                 :children [{:kind :sym
                                                             :name "command"}
                                                            {:kind :str
                                                             :value "set-child"}]}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "set-child"}
                                                            {:kind :sym
                                                             :name "node"}
                                                            {:kind :sym
                                                             :name "request.position"}
                                                            {:kind :sym
                                                             :name "request.child"}]}
                                                {:kind "="
                                                 :children [{:kind :sym
                                                             :name "command"}
                                                            {:kind :str
                                                             :value "insert-child"}]}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "insert-child"}
                                                            {:kind :sym
                                                             :name "node"}
                                                            {:kind :sym
                                                             :name "request.position"}
                                                            {:kind :sym
                                                             :name "request.child"}
                                                            {:kind :sym
                                                             :name "request.name"}]}
                                                {:kind "="
                                                 :children [{:kind :sym
                                                             :name "command"}
                                                            {:kind :str
                                                             :value "remove-child"}]}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "remove-child"}
                                                            {:kind :sym
                                                             :name "node"}
                                                            {:kind :sym
                                                             :name "request.position"}]}
                                                {:kind "="
                                                 :children [{:kind :sym
                                                             :name "command"}
                                                            {:kind :str
                                                             :value "swap-children"}]}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "swap-children"}
                                                            {:kind :sym
                                                             :name "node"}
                                                            {:kind :sym
                                                             :name "request.position"}
                                                            {:kind :sym
                                                             :name "request.other"}]}
                                                {:kind "="
                                                 :children [{:kind :sym
                                                             :name "command"}
                                                            {:kind :str
                                                             :value "replace"}]}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "replace"}
                                                            {:kind :sym
                                                             :name "node"}
                                                            {:kind :sym
                                                             :name "request.old"}
                                                            {:kind :sym
                                                             :name "request.child"}]}
                                                {:kind "="
                                                 :children [{:kind :sym
                                                             :name "command"}
                                                            {:kind :str
                                                             :value "set-value"}]}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "set-value"}
                                                            {:kind :sym
                                                             :name "node"}
                                                            {:kind :sym
                                                             :name "request.value"}]}
                                                {:kind "="
                                                 :children [{:kind :sym
                                                             :name "command"}
                                                            {:kind :str
                                                             :value "set-name"}]}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "set-name"}
                                                            {:kind :sym
                                                             :name "node"}
                                                            {:kind :sym
                                                             :name "request.name"}]}
                                                {:kind "="
                                                 :children [{:kind :sym
                                                             :name "command"}
                                                            {:kind :str
                                                             :value "set-op"}]}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "set-op"}
                                                            {:kind :sym
                                                             :name "node"}
                                                            {:kind :sym
                                                             :name "request.op"}]}
                                                {:kind "="
                                                 :children [{:kind :sym
                                                             :name "command"}
                                                            {:kind :str
                                                             :value "set-params"}]}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "set-params"}
                                                            {:kind :sym
                                                             :name "node"}
                                                            {:kind :sym
                                                             :name "request.params"}]}
                                                {:kind "="
                                                 :children [{:kind :sym
                                                             :name "command"}
                                                            {:kind :str
                                                             :value "set-names"}]}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "set-names"}
                                                            {:kind :sym
                                                             :name "node"}
                                                            {:kind :sym
                                                             :name "request.names"}]}
                                                ; else
                                                {:kind :table
                                                 :keys ["error"]
                                                 :children [; "error"
                                                            {:kind ".."
                                                             :children [{:kind :str
                                                                         :value "unknown edit command: "}
                                                                        {:kind :sym
                                                                         :name "command"}]}]}]}]}]}]}
