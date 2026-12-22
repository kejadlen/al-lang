{:kind :do
 :children [{:kind :local
             :name "store"
             :children [{:kind :call
                         :children [{:kind :sym :name "require"}
                                    {:kind :str :value "store"}]}]}
            {:kind :local
             :name "check"
             :children [{:kind :call
                         :children [{:kind :sym :name "require"}
                                    {:kind :str :value "check"}]}]}
            {:kind :local
             :name "fennel"
             :children [{:kind :call
                         :children [{:kind :sym :name "require"}
                                    {:kind :str :value "fennel"}]}]}
            {:kind :local
             :name "edit"
             :children [{:kind :call
                         :children [{:kind :sym :name "require"}
                                    {:kind :str :value "edit"}]}]}
            {:kind :fn
             :name "integer"
             :params ["s"]
             :children [{:kind :if
                         :children [{:kind :and
                                     :children [{:kind "="
                                                 :children [{:kind :call
                                                             :children [{:kind :sym
                                                                         :name "type"}
                                                                        {:kind :sym
                                                                         :name "s"}]}
                                                            {:kind :str
                                                             :value "string"}]}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "string.find"}
                                                            {:kind :sym
                                                             :name "s"}
                                                            {:kind :str
                                                             :value "^[-+]?%d+$"}]}]}
                                    {:kind :call
                                     :children [{:kind :sym
                                                 :name "math.tointeger"}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "tonumber"}
                                                            {:kind :sym
                                                             :name "s"}]}]}]}]}
            {:kind :fn
             :name "depth"
             :params ["s"]
             :children [{:kind :if
                         :children [{:kind :and
                                     :children [{:kind "="
                                                 :children [{:kind :call
                                                             :children [{:kind :sym
                                                                         :name "type"}
                                                                        {:kind :sym
                                                                         :name "s"}]}
                                                            {:kind :str
                                                             :value "string"}]}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "string.find"}
                                                            {:kind :sym
                                                             :name "s"}
                                                            {:kind :str
                                                             :value "^%+?%d+$"}]}]}
                                    {:kind :call
                                     :children [{:kind :sym
                                                 :name "math.tointeger"}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "tonumber"}
                                                            {:kind :sym
                                                             :name "s"}]}]}]}]}
            {:kind :fn
             :name "print-line"
             :params ["text"]
             :children [{:kind :call
                         :children [{:kind :sym :name "io.write"}
                                    {:kind :sym :name "text"}
                                    {:kind :str :value "\n"}]}
                        {:kind :int :value 0}]}
            {:kind :fn
             :name "fail"
             :params ["message"]
             :children [{:kind :call
                         :children [{:kind :sym :name "error"}
                                    {:kind :sym :name "message"}
                                    {:kind :int :value 0}]}]}
            {:kind :fn
             :name "flag?"
             :params ["word"]
             :children [{:kind :and
                         :children [{:kind "="
                                     :children [{:kind :str :value "-"}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "string.sub"}
                                                            {:kind :sym
                                                             :name "word"}
                                                            {:kind :int
                                                             :value 1}
                                                            {:kind :int
                                                             :value 1}]}]}
                                    {:kind "not="
                                     :children [{:kind :sym :name "word"}
                                                {:kind :str :value "-"}]}
                                    {:kind "="
                                     :children [{:kind :nil}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "integer"}
                                                            {:kind :sym
                                                             :name "word"}]}]}]}]}
            {:kind :fn
             :name "pad"
             :params ["s" "width"]
             :children [{:kind ".."
                         :children [{:kind :sym :name "s"}
                                    {:kind :call
                                     :children [{:kind :sym :name "string.rep"}
                                                {:kind :str :value " "}
                                                {:kind :-
                                                 :children [{:kind :sym
                                                             :name "width"}
                                                            {:kind :length
                                                             :children [{:kind :sym
                                                                         :name "s"}]}]}]}]}]}
            {:kind :fn
             :name "quote-arg"
             :params ["s"]
             :children [{:kind ".."
                         :children [{:kind :str :value "'"}
                                    {:kind :call
                                     :children [{:kind :sym
                                                 :name "string.gsub"}
                                                {:kind :sym :name "s"}
                                                {:kind :str :value "'"}
                                                {:kind :str :value "'\\''"}]}
                                    {:kind :str :value "'"}]}]}
            {:kind :fn
             :name "read-all"
             :params ["path"]
             :children [{:kind :let
                         :names ["f"]
                         :children [; f
                                    {:kind :call
                                     :children [{:kind :sym :name "io.open"}
                                                {:kind :sym :name "path"}
                                                {:kind :str :value "rb"}]}
                                    ; in
                                    {:kind :if
                                     :children [{:kind :sym :name "f"}
                                                {:kind :let
                                                 :names ["text"]
                                                 :children [; text
                                                            {:kind :call
                                                             :children [{:kind :sym
                                                                         :name "f.read"}
                                                                        {:kind :sym
                                                                         :name "f"}
                                                                        {:kind :str
                                                                         :value "a"}]}
                                                            ; in
                                                            {:kind :call
                                                             :children [{:kind :sym
                                                                         :name "f.close"}
                                                                        {:kind :sym
                                                                         :name "f"}]}
                                                            {:kind :sym
                                                             :name "text"}]}
                                                ; else
                                                {:kind :str :value ""}]}]}]}
            {:kind :fn
             :name "formatted"
             :params ["text"]
             :children [{:kind :let
                         :names ["path" "errors" "f"]
                         :children [; path
                                    {:kind :call
                                     :children [{:kind :sym :name "os.tmpname"}]}
                                    ; errors
                                    {:kind :call
                                     :children [{:kind :sym :name "os.tmpname"}]}
                                    ; f
                                    {:kind :call
                                     :children [{:kind :sym :name "io.open"}
                                                {:kind :sym :name "path"}
                                                {:kind :str :value "wb"}]}
                                    ; in
                                    {:kind :call
                                     :children [{:kind :sym :name "f.write"}
                                                {:kind :sym :name "f"}
                                                {:kind :sym :name "text"}]}
                                    {:kind :call
                                     :children [{:kind :sym :name "f.close"}
                                                {:kind :sym :name "f"}]}
                                    {:kind :let
                                     :names ["p" "out" "status" "err"]
                                     :children [; p
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "io.popen"}
                                                            {:kind ".."
                                                             :children [{:kind :str
                                                                         :value "fnlfmt "}
                                                                        {:kind :call
                                                                         :children [{:kind :sym
                                                                                     :name "quote-arg"}
                                                                                    {:kind :sym
                                                                                     :name "path"}]}
                                                                        {:kind :str
                                                                         :value " 2>"}
                                                                        {:kind :call
                                                                         :children [{:kind :sym
                                                                                     :name "quote-arg"}
                                                                                    {:kind :sym
                                                                                     :name "errors"}]}]}]}
                                                ; out
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "p.read"}
                                                            {:kind :sym
                                                             :name "p"}
                                                            {:kind :str
                                                             :value "a"}]}
                                                ; status
                                                {:kind :list
                                                 :children [{:kind :call
                                                             :children [{:kind :sym
                                                                         :name "p.close"}
                                                                        {:kind :sym
                                                                         :name "p"}]}]}
                                                ; err
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "read-all"}
                                                            {:kind :sym
                                                             :name "errors"}]}
                                                ; in
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "os.remove"}
                                                            {:kind :sym
                                                             :name "path"}]}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "os.remove"}
                                                            {:kind :sym
                                                             :name "errors"}]}
                                                {:kind :if
                                                 :children [{:kind "."
                                                             :children [{:kind :sym
                                                                         :name "status"}
                                                                        {:kind :int
                                                                         :value 1}]}
                                                            {:kind :call
                                                             :children [{:kind :sym
                                                                         :name "string.gsub"}
                                                                        {:kind :sym
                                                                         :name "out"}
                                                                        {:kind :str
                                                                         :value "\n+$"}
                                                                        {:kind :str
                                                                         :value ""}]}
                                                            {:kind "="
                                                             :children [{:kind :int
                                                                         :value 127}
                                                                        {:kind "."
                                                                         :children [{:kind :sym
                                                                                     :name "status"}
                                                                                    {:kind :int
                                                                                     :value 3}]}]}
                                                            {:kind :call
                                                             :children [{:kind :sym
                                                                         :name "fail"}
                                                                        {:kind :str
                                                                         :value "`fnlfmt` is required to format what al prints, and it isn't on PATH. Install fnlfmt (https://git.sr.ht/~technomancy/fnlfmt), or run in the dev shell (`nix develop`)."}]}
                                                            ; else
                                                            {:kind :call
                                                             :children [{:kind :sym
                                                                         :name "fail"}
                                                                        {:kind ".."
                                                                         :children [{:kind :str
                                                                                     :value "fnlfmt couldn't format the output: "}
                                                                                    {:kind :sym
                                                                                     :name "err"}]}]}]}]}]}]}
            {:kind :fn
             :name "pair"
             :params ["word" "last"]
             :children [{:kind :let
                         :names ["at"]
                         :children [; at
                                    {:kind :if
                                     :children [{:kind :sym :name "last"}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "string.match"}
                                                            {:kind :sym
                                                             :name "word"}
                                                            {:kind :str
                                                             :value "^.*()="}]}
                                                ; else
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "string.find"}
                                                            {:kind :sym
                                                             :name "word"}
                                                            {:kind :str
                                                             :value "="}
                                                            {:kind :int
                                                             :value 1}
                                                            {:kind :bool
                                                             :value true}]}]}
                                    ; in
                                    {:kind :if
                                     :children [{:kind :sym :name "at"}
                                                {:kind :let
                                                 :names ["id"]
                                                 :children [; id
                                                            {:kind :call
                                                             :children [{:kind :sym
                                                                         :name "integer"}
                                                                        {:kind :call
                                                                         :children [{:kind :sym
                                                                                     :name "string.sub"}
                                                                                    {:kind :sym
                                                                                     :name "word"}
                                                                                    {:kind "+"
                                                                                     :children [{:kind :sym
                                                                                                 :name "at"}
                                                                                                {:kind :int
                                                                                                 :value 1}]}]}]}
                                                            ; in
                                                            {:kind :if
                                                             :children [{:kind :sym
                                                                         :name "id"}
                                                                        {:kind :table
                                                                         :keys ["name"
                                                                                "id"]
                                                                         :children [; "name"
                                                                                    {:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "string.sub"}
                                                                                                {:kind :sym
                                                                                                 :name "word"}
                                                                                                {:kind :int
                                                                                                 :value 1}
                                                                                                {:kind :-
                                                                                                 :children [{:kind :sym
                                                                                                             :name "at"}
                                                                                                            {:kind :int
                                                                                                             :value 1}]}]}
                                                                                    ; "id"
                                                                                    {:kind :sym
                                                                                     :name "id"}]}]}]}]}]}]}
            {:kind :fn
             :name "append"
             :params ["xs" "ys"]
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
                                    {:kind :each
                                     :names ["_" "y"]
                                     :children [{:kind :call
                                                 :children [{:kind :sym
                                                             :name "ipairs"}
                                                            {:kind :sym
                                                             :name "ys"}]}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "table.insert"}
                                                            {:kind :sym
                                                             :name "out"}
                                                            {:kind :sym
                                                             :name "y"}]}]}
                                    {:kind :sym :name "out"}]}]}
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
            {:kind :fn
             :name "insert-new"
             :params ["s" "built"]
             :children [{:kind :if
                         :children [{:kind :sym :name "built.error"}
                                    {:kind :call
                                     :children [{:kind :sym :name "fail"}
                                                {:kind :sym
                                                 :name "built.error"}]}]}
                        {:kind :let
                         :names ["node"]
                         :children [; node
                                    {:kind :sym :name "built.node"}
                                    ; in
                                    {:kind :if
                                     :children [{:kind :sym :name "built.ids"}
                                                {:kind :set
                                                 :children [{:kind :sym
                                                             :name "node.children"}
                                                            {:kind :call
                                                             :children [{:kind :sym
                                                                         :name "store.refs"}
                                                                        {:kind :sym
                                                                         :name "s"}
                                                                        {:kind :sym
                                                                         :name "built.ids"}]}]}]}
                                    {:kind :let
                                     :names ["err"]
                                     :children [; err
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "check"}
                                                            {:kind :sym
                                                             :name "node"}
                                                            {:kind :bool
                                                             :value true}]}
                                                ; in
                                                {:kind :if
                                                 :children [{:kind "not="
                                                             :children [{:kind :sym
                                                                         :name "err"}
                                                                        {:kind :str
                                                                         :value ""}]}
                                                            {:kind :call
                                                             :children [{:kind :sym
                                                                         :name "fail"}
                                                                        {:kind :sym
                                                                         :name "err"}]}]}]}
                                    {:kind :call
                                     :children [{:kind :sym :name "print-line"}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "store.insert"}
                                                            {:kind :sym
                                                             :name "s"}
                                                            {:kind :sym
                                                             :name "node"}]}]}]}]}
            {:kind :fn
             :name "read-file"
             :params ["file"]
             :children [{:kind :if
                         :children [{:kind "="
                                     :children [{:kind :sym :name "file"}
                                                {:kind :str :value "-"}]}
                                    {:kind :call
                                     :children [{:kind :sym :name "io.read"}
                                                {:kind :str :value "a"}]}
                                    ; else
                                    {:kind :let
                                     :names ["opened" "f" "reason" "prefix"]
                                     :children [; opened
                                                {:kind :list
                                                 :children [{:kind :call
                                                             :children [{:kind :sym
                                                                         :name "io.open"}
                                                                        {:kind :sym
                                                                         :name "file"}
                                                                        {:kind :str
                                                                         :value "rb"}]}]}
                                                ; f
                                                {:kind "."
                                                 :children [{:kind :sym
                                                             :name "opened"}
                                                            {:kind :int
                                                             :value 1}]}
                                                ; reason
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "tostring"}
                                                            {:kind "."
                                                             :children [{:kind :sym
                                                                         :name "opened"}
                                                                        {:kind :int
                                                                         :value 2}]}]}
                                                ; prefix
                                                {:kind ".."
                                                 :children [{:kind :sym
                                                             :name "file"}
                                                            {:kind :str
                                                             :value ": "}]}
                                                ; in
                                                {:kind :if
                                                 :children [{:kind "="
                                                             :children [{:kind :nil}
                                                                        {:kind :sym
                                                                         :name "f"}]}
                                                            {:kind :call
                                                             :children [{:kind :sym
                                                                         :name "fail"}
                                                                        {:kind ".."
                                                                         :children [{:kind :str
                                                                                     :value "couldn't read "}
                                                                                    {:kind :sym
                                                                                     :name "file"}
                                                                                    {:kind :str
                                                                                     :value ": "}
                                                                                    {:kind :if
                                                                                     :children [{:kind "="
                                                                                                 :children [{:kind :sym
                                                                                                             :name "prefix"}
                                                                                                            {:kind :call
                                                                                                             :children [{:kind :sym
                                                                                                                         :name "string.sub"}
                                                                                                                        {:kind :sym
                                                                                                                         :name "reason"}
                                                                                                                        {:kind :int
                                                                                                                         :value 1}
                                                                                                                        {:kind :length
                                                                                                                         :children [{:kind :sym
                                                                                                                                     :name "prefix"}]}]}]}
                                                                                                {:kind :call
                                                                                                 :children [{:kind :sym
                                                                                                             :name "string.sub"}
                                                                                                            {:kind :sym
                                                                                                             :name "reason"}
                                                                                                            {:kind "+"
                                                                                                             :children [{:kind :length
                                                                                                                         :children [{:kind :sym
                                                                                                                                     :name "prefix"}]}
                                                                                                                        {:kind :int
                                                                                                                         :value 1}]}]}
                                                                                                ; else
                                                                                                {:kind :sym
                                                                                                 :name "reason"}]}]}]}]}
                                                {:kind :let
                                                 :names ["text"]
                                                 :children [; text
                                                            {:kind :call
                                                             :children [{:kind :sym
                                                                         :name "f.read"}
                                                                        {:kind :sym
                                                                         :name "f"}
                                                                        {:kind :str
                                                                         :value "a"}]}
                                                            ; in
                                                            {:kind :call
                                                             :children [{:kind :sym
                                                                         :name "f.close"}
                                                                        {:kind :sym
                                                                         :name "f"}]}
                                                            {:kind :if
                                                             :children [{:kind "="
                                                                         :children [{:kind :nil}
                                                                                    {:kind :sym
                                                                                     :name "text"}]}
                                                                        {:kind :call
                                                                         :children [{:kind :sym
                                                                                     :name "fail"}
                                                                                    {:kind ".."
                                                                                     :children [{:kind :str
                                                                                                 :value "couldn't read "}
                                                                                                {:kind :sym
                                                                                                 :name "file"}]}]}]}
                                                            {:kind :sym
                                                             :name "text"}]}]}]}]}
            {:kind :fn
             :name "min-int?"
             :params ["form"]
             :children [{:kind :and
                         :children [{:kind "="
                                     :children [{:kind :int :value 3}
                                                {:kind :length
                                                 :children [{:kind :sym
                                                             :name "form"}]}]}
                                    {:kind :call
                                     :children [{:kind :sym
                                                 :name "fennel.sym?"}
                                                {:kind "."
                                                 :children [{:kind :sym
                                                             :name "form"}
                                                            {:kind :int
                                                             :value 1}]}]}
                                    {:kind "="
                                     :children [{:kind :str :value "-"}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "tostring"}
                                                            {:kind "."
                                                             :children [{:kind :sym
                                                                         :name "form"}
                                                                        {:kind :int
                                                                         :value 1}]}]}]}
                                    {:kind "="
                                     :children [{:kind :call
                                                 :children [{:kind :sym
                                                             :name "math.type"}
                                                            {:kind "."
                                                             :children [{:kind :sym
                                                                         :name "form"}
                                                                        {:kind :int
                                                                         :value 2}]}]}
                                                {:kind :str :value "integer"}]}
                                    {:kind "="
                                     :children [{:kind "."
                                                 :children [{:kind :sym
                                                             :name "form"}
                                                            {:kind :int
                                                             :value 2}]}
                                                {:kind :int
                                                 :value -9223372036854775807}]}
                                    {:kind "="
                                     :children [{:kind "."
                                                 :children [{:kind :sym
                                                             :name "form"}
                                                            {:kind :int
                                                             :value 3}]}
                                                {:kind :int :value 1}]}]}]}
            {:kind :fn
             :name "plain"
             :params ["form"]
             :children [{:kind :let
                         :names ["t"]
                         :children [; t
                                    {:kind :call
                                     :children [{:kind :sym :name "type"}
                                                {:kind :sym :name "form"}]}
                                    ; in
                                    {:kind :if
                                     :children [{:kind :or
                                                 :children [{:kind "="
                                                             :children [{:kind :sym
                                                                         :name "t"}
                                                                        {:kind :str
                                                                         :value "string"}]}
                                                            {:kind "="
                                                             :children [{:kind :sym
                                                                         :name "t"}
                                                                        {:kind :str
                                                                         :value "boolean"}]}
                                                            {:kind "="
                                                             :children [{:kind :sym
                                                                         :name "t"}
                                                                        {:kind :str
                                                                         :value "number"}]}]}
                                                {:kind :sym :name "form"}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "fennel.list?"}
                                                            {:kind :sym
                                                             :name "form"}]}
                                                {:kind :if
                                                 :children [{:kind :call
                                                             :children [{:kind :sym
                                                                         :name "min-int?"}
                                                                        {:kind :sym
                                                                         :name "form"}]}
                                                            {:kind :sym
                                                             :name "math.mininteger"}
                                                            ; else
                                                            {:kind :call
                                                             :children [{:kind :sym
                                                                         :name "fail"}
                                                                        {:kind :str
                                                                         :value "the only list accepted is (- -9223372036854775807 1), the smallest integer"}]}]}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "fennel.sequence?"}
                                                            {:kind :sym
                                                             :name "form"}]}
                                                {:kind :let
                                                 :names ["out"]
                                                 :children [; out
                                                            {:kind :list
                                                             :children []}
                                                            ; in
                                                            {:kind :each
                                                             :names ["_"
                                                                     "item"]
                                                             :children [{:kind :call
                                                                         :children [{:kind :sym
                                                                                     :name "ipairs"}
                                                                                    {:kind :sym
                                                                                     :name "form"}]}
                                                                        {:kind :call
                                                                         :children [{:kind :sym
                                                                                     :name "table.insert"}
                                                                                    {:kind :sym
                                                                                     :name "out"}
                                                                                    {:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "plain"}
                                                                                                {:kind :sym
                                                                                                 :name "item"}]}]}]}
                                                            {:kind :sym
                                                             :name "out"}]}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "fennel.table?"}
                                                            {:kind :sym
                                                             :name "form"}]}
                                                {:kind :let
                                                 :names ["out"]
                                                 :children [; out
                                                            {:kind :table
                                                             :keys []
                                                             :children []}
                                                            ; in
                                                            {:kind :each
                                                             :names ["_" "key"]
                                                             :children [{:kind :call
                                                                         :children [{:kind :sym
                                                                                     :name "ipairs"}
                                                                                    {:kind "."
                                                                                     :children [{:kind :call
                                                                                                 :children [{:kind :sym
                                                                                                             :name "getmetatable"}
                                                                                                            {:kind :sym
                                                                                                             :name "form"}]}
                                                                                                {:kind :str
                                                                                                 :value "keys"}]}]}
                                                                        {:kind :if
                                                                         :children [{:kind "not="
                                                                                     :children [{:kind :call
                                                                                                 :children [{:kind :sym
                                                                                                             :name "type"}
                                                                                                            {:kind :sym
                                                                                                             :name "key"}]}
                                                                                                {:kind :str
                                                                                                 :value "string"}]}
                                                                                    {:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "fail"}
                                                                                                {:kind ".."
                                                                                                 :children [{:kind :str
                                                                                                             :value "table keys must be strings such as :kind, not "}
                                                                                                            {:kind :call
                                                                                                             :children [{:kind :sym
                                                                                                                         :name "fennel.view"}
                                                                                                                        {:kind :sym
                                                                                                                         :name "key"}]}]}]}]}
                                                                        {:kind :if
                                                                         :children [{:kind "not="
                                                                                     :children [{:kind :nil}
                                                                                                {:kind "."
                                                                                                 :children [{:kind :sym
                                                                                                             :name "out"}
                                                                                                            {:kind :sym
                                                                                                             :name "key"}]}]}
                                                                                    {:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "fail"}
                                                                                                {:kind ".."
                                                                                                 :children [{:kind :str
                                                                                                             :value "duplicate key :"}
                                                                                                            {:kind :sym
                                                                                                             :name "key"}]}]}]}
                                                                        {:kind :set
                                                                         :children [{:kind "."
                                                                                     :children [{:kind :sym
                                                                                                 :name "out"}
                                                                                                {:kind :sym
                                                                                                 :name "key"}]}
                                                                                    {:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "plain"}
                                                                                                {:kind "."
                                                                                                 :children [{:kind :sym
                                                                                                             :name "form"}
                                                                                                            {:kind :sym
                                                                                                             :name "key"}]}]}]}]}
                                                            {:kind :sym
                                                             :name "out"}]}
                                                ; else
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "fail"}
                                                            {:kind ".."
                                                             :children [{:kind :str
                                                                         :value "unexpected `"}
                                                                        {:kind :call
                                                                         :children [{:kind :sym
                                                                                     :name "fennel.view"}
                                                                                    {:kind :sym
                                                                                     :name "form"}]}
                                                                        {:kind :str
                                                                         :value "`: expected a table, sequence, string, :keyword, integer, true, or false"}]}]}]}]}]}
            {:kind :fn
             :name "read-tree"
             :params ["text" "file"]
             :children [{:kind :let
                         :names ["next-form" "read" "first"]
                         :children [; next-form
                                    {:kind :call
                                     :children [{:kind :sym
                                                 :name "fennel.parser"}
                                                {:kind :sym :name "text"}
                                                {:kind :sym :name "file"}
                                                {:kind :table
                                                 :keys ["error-pinpoint"]
                                                 :children [; "error-pinpoint"
                                                            {:kind :bool
                                                             :value false}]}]}
                                    ; read
                                    {:kind :fn
                                     :params []
                                     :children [{:kind :let
                                                 :names ["outcome"]
                                                 :children [; outcome
                                                            {:kind :list
                                                             :children [{:kind :call
                                                                         :children [{:kind :sym
                                                                                     :name "pcall"}
                                                                                    {:kind :sym
                                                                                     :name "next-form"}]}]}
                                                            ; in
                                                            {:kind :if
                                                             :children [{:kind :not
                                                                         :children [{:kind "."
                                                                                     :children [{:kind :sym
                                                                                                 :name "outcome"}
                                                                                                {:kind :int
                                                                                                 :value 1}]}]}
                                                                        {:kind :call
                                                                         :children [{:kind :sym
                                                                                     :name "fail"}
                                                                                    {:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "string.match"}
                                                                                                {:kind :call
                                                                                                 :children [{:kind :sym
                                                                                                             :name "tostring"}
                                                                                                            {:kind "."
                                                                                                             :children [{:kind :sym
                                                                                                                         :name "outcome"}
                                                                                                                        {:kind :int
                                                                                                                         :value 2}]}]}
                                                                                                {:kind :str
                                                                                                 :value "^[^\n]*"}]}]}]}
                                                            {:kind :sym
                                                             :name "outcome"}]}]}
                                    ; first
                                    {:kind :call
                                     :children [{:kind :sym :name "read"}]}
                                    ; in
                                    {:kind :if
                                     :children [{:kind :not
                                                 :children [{:kind "."
                                                             :children [{:kind :sym
                                                                         :name "first"}
                                                                        {:kind :int
                                                                         :value 2}]}]}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "fail"}
                                                            {:kind :str
                                                             :value "the file holds no tree"}]}]}
                                    {:kind :if
                                     :children [{:kind "."
                                                 :children [{:kind :call
                                                             :children [{:kind :sym
                                                                         :name "read"}]}
                                                            {:kind :int
                                                             :value 2}]}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "fail"}
                                                            {:kind :str
                                                             :value "unexpected text after the tree: a file holds one tree"}]}]}
                                    {:kind :call
                                     :children [{:kind :sym :name "plain"}
                                                {:kind "."
                                                 :children [{:kind :sym
                                                             :name "first"}
                                                            {:kind :int
                                                             :value 3}]}]}]}]}
            {:kind :fn
             :name "import"
             :params ["s" "file"]
             :children [{:kind :let
                         :names ["text" "outcome"]
                         :children [; text
                                    {:kind :call
                                     :children [{:kind :sym :name "read-file"}
                                                {:kind :sym :name "file"}]}
                                    ; outcome
                                    {:kind :list
                                     :children [{:kind :call
                                                 :children [{:kind :sym
                                                             :name "pcall"}
                                                            {:kind :fn
                                                             :params []
                                                             :children [{:kind :let
                                                                         :names ["tree"
                                                                                 "err"]
                                                                         :children [; tree
                                                                                    {:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "read-tree"}
                                                                                                {:kind :sym
                                                                                                 :name "text"}
                                                                                                {:kind :sym
                                                                                                 :name "file"}]}
                                                                                    ; err
                                                                                    {:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "check"}
                                                                                                {:kind :sym
                                                                                                 :name "tree"}]}
                                                                                    ; in
                                                                                    {:kind :if
                                                                                     :children [{:kind "not="
                                                                                                 :children [{:kind :sym
                                                                                                             :name "err"}
                                                                                                            {:kind :str
                                                                                                             :value ""}]}
                                                                                                {:kind :call
                                                                                                 :children [{:kind :sym
                                                                                                             :name "fail"}
                                                                                                            {:kind :sym
                                                                                                             :name "err"}]}]}
                                                                                    {:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "store.insert"}
                                                                                                {:kind :sym
                                                                                                 :name "s"}
                                                                                                {:kind :sym
                                                                                                 :name "tree"}]}]}]}]}]}
                                    ; in
                                    {:kind :if
                                     :children [{:kind "."
                                                 :children [{:kind :sym
                                                             :name "outcome"}
                                                            {:kind :int
                                                             :value 1}]}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "print-line"}
                                                            {:kind "."
                                                             :children [{:kind :sym
                                                                         :name "outcome"}
                                                                        {:kind :int
                                                                         :value 2}]}]}
                                                ; else
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "fail"}
                                                            {:kind ".."
                                                             :children [{:kind :str
                                                                         :value "couldn't import "}
                                                                        {:kind :sym
                                                                         :name "file"}
                                                                        {:kind :str
                                                                         :value ": "}
                                                                        {:kind :call
                                                                         :children [{:kind :sym
                                                                                     :name "tostring"}
                                                                                    {:kind "."
                                                                                     :children [{:kind :sym
                                                                                                 :name "outcome"}
                                                                                                {:kind :int
                                                                                                 :value 2}]}]}]}]}]}]}]}
            {:kind :fn
             :name "cycle-error"
             :params ["parent" "child"]
             :children [{:kind ".."
                         :children [{:kind :str :value "can't put entity "}
                                    {:kind :sym :name "child"}
                                    {:kind :str :value " under entity "}
                                    {:kind :sym :name "parent"}
                                    {:kind :str :value ": "}
                                    {:kind :sym :name "parent"}
                                    {:kind :str :value " is inside "}
                                    {:kind :sym :name "child"}
                                    {:kind :str
                                     :value "'s subtree, so the tree would contain itself"}]}]}
            {:kind :fn
             :name "checked"
             :params ["result"]
             :children [{:kind :if
                         :children [{:kind :sym :name "result.error"}
                                    {:kind :call
                                     :children [{:kind :sym :name "fail"}
                                                {:kind :sym
                                                 :name "result.error"}]}]}
                        {:kind :let
                         :names ["unstored"]
                         :children [; unstored
                                    {:kind :table :keys [] :children []}
                                    ; in
                                    {:kind :each
                                     :names ["k" "v"]
                                     :children [{:kind :call
                                                 :children [{:kind :sym
                                                             :name "pairs"}
                                                            {:kind :sym
                                                             :name "result.node"}]}
                                                {:kind :if
                                                 :children [{:kind "not="
                                                             :children [{:kind :sym
                                                                         :name "k"}
                                                                        {:kind :str
                                                                         :value "id"}]}
                                                            {:kind :set
                                                             :children [{:kind "."
                                                                         :children [{:kind :sym
                                                                                     :name "unstored"}
                                                                                    {:kind :sym
                                                                                     :name "k"}]}
                                                                        {:kind :sym
                                                                         :name "v"}]}]}]}
                                    {:kind :let
                                     :names ["err"]
                                     :children [; err
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "check"}
                                                            {:kind :sym
                                                             :name "unstored"}
                                                            {:kind :bool
                                                             :value true}]}
                                                ; in
                                                {:kind :if
                                                 :children [{:kind "not="
                                                             :children [{:kind :sym
                                                                         :name "err"}
                                                                        {:kind :str
                                                                         :value ""}]}
                                                            {:kind :call
                                                             :children [{:kind :sym
                                                                         :name "fail"}
                                                                        {:kind :sym
                                                                         :name "err"}]}]}]}]}
                        {:kind :sym :name "result.node"}]}
            {:kind :fn
             :name "edit-one"
             :params ["s" "id" "request" "child-id"]
             :children [{:kind :set
                         :children [{:kind :sym :name "request.node"}
                                    {:kind :call
                                     :children [{:kind :sym :name "store.node"}
                                                {:kind :sym :name "s"}
                                                {:kind :sym :name "id"}]}]}
                        {:kind :if
                         :children [{:kind :sym :name "child-id"}
                                    {:kind :set
                                     :children [{:kind :sym
                                                 :name "request.child"}
                                                {:kind "."
                                                 :children [{:kind :call
                                                             :children [{:kind :sym
                                                                         :name "store.refs"}
                                                                        {:kind :sym
                                                                         :name "s"}
                                                                        {:kind :list
                                                                         :children [{:kind :sym
                                                                                     :name "child-id"}]}]}
                                                            {:kind :int
                                                             :value 1}]}]}]}
                        {:kind :let
                         :names ["result"]
                         :children [; result
                                    {:kind :call
                                     :children [{:kind :sym :name "edit"}
                                                {:kind :sym :name "request"}]}
                                    ; in
                                    {:kind :if
                                     :children [{:kind :and
                                                 :children [{:kind :sym
                                                             :name "child-id"}
                                                            {:kind :not
                                                             :children [{:kind :sym
                                                                         :name "result.error"}]}
                                                            {:kind :call
                                                             :children [{:kind :sym
                                                                         :name "store.within?"}
                                                                        {:kind :sym
                                                                         :name "s"}
                                                                        {:kind :sym
                                                                         :name "child-id"}
                                                                        {:kind :sym
                                                                         :name "id"}]}]}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "fail"}
                                                            {:kind :call
                                                             :children [{:kind :sym
                                                                         :name "cycle-error"}
                                                                        {:kind :sym
                                                                         :name "id"}
                                                                        {:kind :sym
                                                                         :name "child-id"}]}]}]}
                                    {:kind :call
                                     :children [{:kind :sym
                                                 :name "store.update"}
                                                {:kind :sym :name "s"}
                                                {:kind :list
                                                 :children [{:kind :call
                                                             :children [{:kind :sym
                                                                         :name "checked"}
                                                                        {:kind :sym
                                                                         :name "result"}]}]}]}
                                    {:kind :int :value 0}]}]}
            {:kind :fn
             :name "replace-all"
             :params ["s" "old" "new"]
             :children [{:kind :let
                         :names ["places" "nodes" "seen"]
                         :children [; places
                                    {:kind :call
                                     :children [{:kind :sym
                                                 :name "store.parents"}
                                                {:kind :sym :name "s"}
                                                {:kind :sym :name "old"}]}
                                    ; nodes
                                    {:kind :list :children []}
                                    ; seen
                                    {:kind :table :keys [] :children []}
                                    ; in
                                    {:kind :if
                                     :children [{:kind "="
                                                 :children [{:kind :int
                                                             :value 0}
                                                            {:kind :length
                                                             :children [{:kind :sym
                                                                         :name "places"}]}]}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "fail"}
                                                            {:kind ".."
                                                             :children [{:kind :str
                                                                         :value "entity "}
                                                                        {:kind :sym
                                                                         :name "old"}
                                                                        {:kind :str
                                                                         :value " has no parent; it is a root, so use the other entity's ID in its place"}]}]}]}
                                    {:kind :let
                                     :names ["child"]
                                     :children [; child
                                                {:kind "."
                                                 :children [{:kind :call
                                                             :children [{:kind :sym
                                                                         :name "store.refs"}
                                                                        {:kind :sym
                                                                         :name "s"}
                                                                        {:kind :list
                                                                         :children [{:kind :sym
                                                                                     :name "new"}]}]}
                                                            {:kind :int
                                                             :value 1}]}
                                                ; in
                                                {:kind :each
                                                 :names ["_" "place"]
                                                 :children [{:kind :call
                                                             :children [{:kind :sym
                                                                         :name "ipairs"}
                                                                        {:kind :sym
                                                                         :name "places"}]}
                                                            {:kind :let
                                                             :names ["parent"]
                                                             :children [; parent
                                                                        {:kind "."
                                                                         :children [{:kind :sym
                                                                                     :name "place"}
                                                                                    {:kind :int
                                                                                     :value 1}]}
                                                                        ; in
                                                                        {:kind :if
                                                                         :children [{:kind :not
                                                                                     :children [{:kind "."
                                                                                                 :children [{:kind :sym
                                                                                                             :name "seen"}
                                                                                                            {:kind :sym
                                                                                                             :name "parent"}]}]}
                                                                                    {:kind :do
                                                                                     :children [{:kind :set
                                                                                                 :children [{:kind "."
                                                                                                             :children [{:kind :sym
                                                                                                                         :name "seen"}
                                                                                                                        {:kind :sym
                                                                                                                         :name "parent"}]}
                                                                                                            {:kind :bool
                                                                                                             :value true}]}
                                                                                                {:kind :if
                                                                                                 :children [{:kind :call
                                                                                                             :children [{:kind :sym
                                                                                                                         :name "store.within?"}
                                                                                                                        {:kind :sym
                                                                                                                         :name "s"}
                                                                                                                        {:kind :sym
                                                                                                                         :name "new"}
                                                                                                                        {:kind :sym
                                                                                                                         :name "parent"}]}
                                                                                                            {:kind :call
                                                                                                             :children [{:kind :sym
                                                                                                                         :name "fail"}
                                                                                                                        {:kind :call
                                                                                                                         :children [{:kind :sym
                                                                                                                                     :name "cycle-error"}
                                                                                                                                    {:kind :sym
                                                                                                                                     :name "parent"}
                                                                                                                                    {:kind :sym
                                                                                                                                     :name "new"}]}]}]}
                                                                                                {:kind :call
                                                                                                 :children [{:kind :sym
                                                                                                             :name "table.insert"}
                                                                                                            {:kind :sym
                                                                                                             :name "nodes"}
                                                                                                            {:kind :call
                                                                                                             :children [{:kind :sym
                                                                                                                         :name "checked"}
                                                                                                                        {:kind :call
                                                                                                                         :children [{:kind :sym
                                                                                                                                     :name "edit"}
                                                                                                                                    {:kind :table
                                                                                                                                     :keys ["command"
                                                                                                                                            "node"
                                                                                                                                            "old"
                                                                                                                                            "child"]
                                                                                                                                     :children [; "command"
                                                                                                                                                {:kind :str
                                                                                                                                                 :value "replace"}
                                                                                                                                                ; "node"
                                                                                                                                                {:kind :call
                                                                                                                                                 :children [{:kind :sym
                                                                                                                                                             :name "store.node"}
                                                                                                                                                            {:kind :sym
                                                                                                                                                             :name "s"}
                                                                                                                                                            {:kind :sym
                                                                                                                                                             :name "parent"}]}
                                                                                                                                                ; "old"
                                                                                                                                                {:kind :sym
                                                                                                                                                 :name "old"}
                                                                                                                                                ; "child"
                                                                                                                                                {:kind :sym
                                                                                                                                                 :name "child"}]}]}]}]}]}]}]}]}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "store.update"}
                                                            {:kind :sym
                                                             :name "s"}
                                                            {:kind :sym
                                                             :name "nodes"}]}
                                                {:kind :int :value 0}]}]}]}
            {:kind :fn
             :name "arg"
             :params ["key" "kind" "help"]
             :children [{:kind :table
                         :keys ["key" "kind" "help"]
                         :children [; "key"
                                    {:kind :sym :name "key"}
                                    ; "kind"
                                    {:kind :sym :name "kind"}
                                    ; "help"
                                    {:kind :sym :name "help"}]}]}
            {:kind :fn
             :name "maybe"
             :params ["key" "kind" "help"]
             :children [{:kind :table
                         :keys ["key" "kind" "help" "optional"]
                         :children [; "key"
                                    {:kind :sym :name "key"}
                                    ; "kind"
                                    {:kind :sym :name "kind"}
                                    ; "help"
                                    {:kind :sym :name "help"}
                                    ; "optional"
                                    {:kind :bool :value true}]}]}
            {:kind :fn
             :name "many"
             :params ["key" "kind" "least" "help"]
             :children [{:kind :table
                         :keys ["key" "kind" "help" "many" "least"]
                         :children [; "key"
                                    {:kind :sym :name "key"}
                                    ; "kind"
                                    {:kind :sym :name "kind"}
                                    ; "help"
                                    {:kind :sym :name "help"}
                                    ; "many"
                                    {:kind :bool :value true}
                                    ; "least"
                                    {:kind :sym :name "least"}]}]}
            {:kind :fn
             :name "option"
             :params ["flag" "kind" "help"]
             :children [{:kind :table
                         :keys ["flag" "key" "kind" "help"]
                         :children [; "flag"
                                    {:kind :sym :name "flag"}
                                    ; "key"
                                    {:kind :call
                                     :children [{:kind :sym :name "string.sub"}
                                                {:kind :sym :name "flag"}
                                                {:kind :int :value 3}]}
                                    ; "kind"
                                    {:kind :sym :name "kind"}
                                    ; "help"
                                    {:kind :sym :name "help"}]}]}
            {:kind :fn
             :name "required"
             :params ["flag" "kind" "help"]
             :children [{:kind :table
                         :keys ["flag" "key" "kind" "help" "required"]
                         :children [; "flag"
                                    {:kind :sym :name "flag"}
                                    ; "key"
                                    {:kind :call
                                     :children [{:kind :sym :name "string.sub"}
                                                {:kind :sym :name "flag"}
                                                {:kind :int :value 3}]}
                                    ; "kind"
                                    {:kind :sym :name "kind"}
                                    ; "help"
                                    {:kind :sym :name "help"}
                                    ; "required"
                                    {:kind :bool :value true}]}]}
            {:kind :fn
             :name "repeated"
             :params ["flag" "kind" "help"]
             :children [{:kind :table
                         :keys ["flag" "key" "kind" "help" "many" "required"]
                         :children [; "flag"
                                    {:kind :sym :name "flag"}
                                    ; "key"
                                    {:kind :call
                                     :children [{:kind :sym :name "string.sub"}
                                                {:kind :sym :name "flag"}
                                                {:kind :int :value 3}]}
                                    ; "kind"
                                    {:kind :sym :name "kind"}
                                    ; "help"
                                    {:kind :sym :name "help"}
                                    ; "many"
                                    {:kind :bool :value true}
                                    ; "required"
                                    {:kind :bool :value true}]}]}
            {:kind :local
             :name "body-option"
             :children [{:kind :call
                         :children [{:kind :sym :name "repeated"}
                                    {:kind :str :value "--body"}
                                    {:kind :str :value "id"}
                                    {:kind :str
                                     :value "The body expressions' entity IDs, in order"}]}]}
            {:kind :local
             :name "placeholders"
             :children [{:kind :table
                         :keys ["id"
                                "int"
                                "position"
                                "depth"
                                "bool"
                                "text"
                                "name"
                                "file"
                                "op"
                                "binding"
                                "entry"]
                         :children [; "id"
                                    {:kind :str :value "ID"}
                                    ; "int"
                                    {:kind :str :value "INTEGER"}
                                    ; "position"
                                    {:kind :str :value "POSITION"}
                                    ; "depth"
                                    {:kind :str :value "N"}
                                    ; "bool"
                                    {:kind :str :value "BOOL"}
                                    ; "text"
                                    {:kind :str :value "TEXT"}
                                    ; "name"
                                    {:kind :str :value "NAME"}
                                    ; "file"
                                    {:kind :str :value "FILE"}
                                    ; "op"
                                    {:kind :str :value "OP"}
                                    ; "binding"
                                    {:kind :str :value "NAME=ID"}
                                    ; "entry"
                                    {:kind :str :value "KEY=ID"}]}]}
            {:kind :local
             :name "expected"
             :children [{:kind :table
                         :keys ["id"
                                "int"
                                "position"
                                "depth"
                                "bool"
                                "binding"
                                "entry"]
                         :children [; "id"
                                    {:kind :str
                                     :value "an entity ID, an integer such as 7"}
                                    ; "int"
                                    {:kind :str
                                     :value "a 64-bit integer such as 5 or -7"}
                                    ; "position"
                                    {:kind :str
                                     :value "a 1-based position, a whole number such as 1"}
                                    ; "depth"
                                    {:kind :str
                                     :value "a number of levels, a whole number such as 2"}
                                    ; "bool"
                                    {:kind :str :value "true or false"}
                                    ; "binding"
                                    {:kind :str
                                     :value "NAME=ID, such as fact=7"}
                                    ; "entry"
                                    {:kind :str
                                     :value "KEY=ID, such as kind=4"}]}]}
            {:kind :fn
             :name "label"
             :params ["a"]
             :children [{:kind :or
                         :children [{:kind :sym :name "a.label"}
                                    {:kind :if
                                     :children [{:kind :or
                                                 :children [{:kind "="
                                                             :children [{:kind :sym
                                                                         :name "a.kind"}
                                                                        {:kind :str
                                                                         :value "binding"}]}
                                                            {:kind "="
                                                             :children [{:kind :sym
                                                                         :name "a.kind"}
                                                                        {:kind :str
                                                                         :value "entry"}]}]}
                                                {:kind "."
                                                 :children [{:kind :sym
                                                             :name "placeholders"}
                                                            {:kind :sym
                                                             :name "a.kind"}]}]}
                                    {:kind :call
                                     :children [{:kind :sym
                                                 :name "string.upper"}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "string.gsub"}
                                                            {:kind :sym
                                                             :name "a.key"}
                                                            {:kind :str
                                                             :value "-"}
                                                            {:kind :str
                                                             :value "_"}]}]}]}]}
            {:kind :fn
             :name "arg-usage"
             :params ["a"]
             :children [{:kind :let
                         :names ["l"]
                         :children [; l
                                    {:kind :call
                                     :children [{:kind :sym :name "label"}
                                                {:kind :sym :name "a"}]}
                                    ; in
                                    {:kind :if
                                     :children [{:kind :and
                                                 :children [{:kind :sym
                                                             :name "a.many"}
                                                            {:kind "="
                                                             :children [{:kind :sym
                                                                         :name "a.least"}
                                                                        {:kind :int
                                                                         :value 2}]}]}
                                                {:kind ".."
                                                 :children [{:kind :str
                                                             :value "<"}
                                                            {:kind :sym
                                                             :name "l"}
                                                            {:kind :str
                                                             :value "> <"}
                                                            {:kind :sym
                                                             :name "l"}
                                                            {:kind :str
                                                             :value ">..."}]}
                                                {:kind :and
                                                 :children [{:kind :sym
                                                             :name "a.many"}
                                                            {:kind "="
                                                             :children [{:kind :sym
                                                                         :name "a.least"}
                                                                        {:kind :int
                                                                         :value 1}]}]}
                                                {:kind ".."
                                                 :children [{:kind :str
                                                             :value "<"}
                                                            {:kind :sym
                                                             :name "l"}
                                                            {:kind :str
                                                             :value ">..."}]}
                                                {:kind :sym :name "a.many"}
                                                {:kind ".."
                                                 :children [{:kind :str
                                                             :value "["}
                                                            {:kind :sym
                                                             :name "l"}
                                                            {:kind :str
                                                             :value "]..."}]}
                                                {:kind :sym :name "a.optional"}
                                                {:kind ".."
                                                 :children [{:kind :str
                                                             :value "["}
                                                            {:kind :sym
                                                             :name "l"}
                                                            {:kind :str
                                                             :value "]"}]}
                                                ; else
                                                {:kind ".."
                                                 :children [{:kind :str
                                                             :value "<"}
                                                            {:kind :sym
                                                             :name "l"}
                                                            {:kind :str
                                                             :value ">"}]}]}]}]}
            {:kind :fn
             :name "option-usage"
             :params ["o"]
             :children [{:kind ".."
                         :children [{:kind :sym :name "o.flag"}
                                    {:kind :str :value " <"}
                                    {:kind "."
                                     :children [{:kind :sym
                                                 :name "placeholders"}
                                                {:kind :sym :name "o.kind"}]}
                                    {:kind :str :value ">"}
                                    {:kind :if
                                     :children [{:kind :sym :name "o.many"}
                                                {:kind :str :value "..."}
                                                ; else
                                                {:kind :str :value ""}]}]}]}
            {:kind :fn
             :name "usage"
             :params ["c"]
             :children [{:kind :let
                         :names ["words"]
                         :children [; words
                                    {:kind :list
                                     :children [{:kind ".."
                                                 :children [{:kind :str
                                                             :value "al --db <FILE> "}
                                                            {:kind :sym
                                                             :name "c.name"}]}]}
                                    ; in
                                    {:kind :var
                                     :name "optional"
                                     :children [{:kind :bool :value false}]}
                                    {:kind :each
                                     :names ["_" "o"]
                                     :children [{:kind :call
                                                 :children [{:kind :sym
                                                             :name "ipairs"}
                                                            {:kind :or
                                                             :children [{:kind :sym
                                                                         :name "c.options"}
                                                                        {:kind :list
                                                                         :children []}]}]}
                                                {:kind :if
                                                 :children [{:kind :not
                                                             :children [{:kind :sym
                                                                         :name "o.required"}]}
                                                            {:kind :set
                                                             :children [{:kind :sym
                                                                         :name "optional"}
                                                                        {:kind :bool
                                                                         :value true}]}]}]}
                                    {:kind :if
                                     :children [{:kind :sym :name "optional"}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "table.insert"}
                                                            {:kind :sym
                                                             :name "words"}
                                                            {:kind :str
                                                             :value "[OPTIONS]"}]}]}
                                    {:kind :each
                                     :names ["_" "o"]
                                     :children [{:kind :call
                                                 :children [{:kind :sym
                                                             :name "ipairs"}
                                                            {:kind :or
                                                             :children [{:kind :sym
                                                                         :name "c.options"}
                                                                        {:kind :list
                                                                         :children []}]}]}
                                                {:kind :if
                                                 :children [{:kind :sym
                                                             :name "o.required"}
                                                            {:kind :call
                                                             :children [{:kind :sym
                                                                         :name "table.insert"}
                                                                        {:kind :sym
                                                                         :name "words"}
                                                                        {:kind :call
                                                                         :children [{:kind :sym
                                                                                     :name "option-usage"}
                                                                                    {:kind :sym
                                                                                     :name "o"}]}]}]}]}
                                    {:kind :each
                                     :names ["_" "a"]
                                     :children [{:kind :call
                                                 :children [{:kind :sym
                                                             :name "ipairs"}
                                                            {:kind :or
                                                             :children [{:kind :sym
                                                                         :name "c.args"}
                                                                        {:kind :list
                                                                         :children []}]}]}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "table.insert"}
                                                            {:kind :sym
                                                             :name "words"}
                                                            {:kind :call
                                                             :children [{:kind :sym
                                                                         :name "arg-usage"}
                                                                        {:kind :sym
                                                                         :name "a"}]}]}]}
                                    {:kind :call
                                     :children [{:kind :sym
                                                 :name "table.concat"}
                                                {:kind :sym :name "words"}
                                                {:kind :str :value " "}]}]}]}
            {:kind :fn
             :name "convert"
             :params ["kind" "word"]
             :children [{:kind :if
                         :children [{:kind :or
                                     :children [{:kind "="
                                                 :children [{:kind :sym
                                                             :name "kind"}
                                                            {:kind :str
                                                             :value "id"}]}
                                                {:kind "="
                                                 :children [{:kind :sym
                                                             :name "kind"}
                                                            {:kind :str
                                                             :value "int"}]}]}
                                    {:kind :call
                                     :children [{:kind :sym :name "integer"}
                                                {:kind :sym :name "word"}]}
                                    {:kind :or
                                     :children [{:kind "="
                                                 :children [{:kind :sym
                                                             :name "kind"}
                                                            {:kind :str
                                                             :value "position"}]}
                                                {:kind "="
                                                 :children [{:kind :sym
                                                             :name "kind"}
                                                            {:kind :str
                                                             :value "depth"}]}]}
                                    {:kind :call
                                     :children [{:kind :sym :name "depth"}
                                                {:kind :sym :name "word"}]}
                                    {:kind "="
                                     :children [{:kind :sym :name "kind"}
                                                {:kind :str :value "bool"}]}
                                    {:kind :if
                                     :children [{:kind "="
                                                 :children [{:kind :sym
                                                             :name "word"}
                                                            {:kind :str
                                                             :value "true"}]}
                                                {:kind :bool :value true}
                                                {:kind "="
                                                 :children [{:kind :sym
                                                             :name "word"}
                                                            {:kind :str
                                                             :value "false"}]}
                                                {:kind :bool :value false}]}
                                    {:kind "="
                                     :children [{:kind :sym :name "kind"}
                                                {:kind :str :value "binding"}]}
                                    {:kind :call
                                     :children [{:kind :sym :name "pair"}
                                                {:kind :sym :name "word"}
                                                {:kind :bool :value false}]}
                                    {:kind "="
                                     :children [{:kind :sym :name "kind"}
                                                {:kind :str :value "entry"}]}
                                    {:kind :call
                                     :children [{:kind :sym :name "pair"}
                                                {:kind :sym :name "word"}
                                                {:kind :bool :value true}]}
                                    ; else
                                    {:kind :sym :name "word"}]}]}
            {:kind :fn
             :name "accepts-hyphen?"
             :params ["kind"]
             :children [{:kind :or
                         :children [{:kind "="
                                     :children [{:kind :sym :name "kind"}
                                                {:kind :str :value "text"}]}
                                    {:kind "="
                                     :children [{:kind :sym :name "kind"}
                                                {:kind :str :value "op"}]}]}]}
            {:kind :fn
             :name "slot"
             :params ["c" "n"]
             :children [{:kind :var :name "found" :children [{:kind :nil}]}
                        {:kind :each
                         :names ["i" "a"]
                         :children [{:kind :call
                                     :children [{:kind :sym :name "ipairs"}
                                                {:kind :or
                                                 :children [{:kind :sym
                                                             :name "c.args"}
                                                            {:kind :list
                                                             :children []}]}]}
                                    {:kind :if
                                     :children [{:kind :and
                                                 :children [{:kind "="
                                                             :children [{:kind :nil}
                                                                        {:kind :sym
                                                                         :name "found"}]}
                                                            {:kind :or
                                                             :children [{:kind "="
                                                                         :children [{:kind :sym
                                                                                     :name "i"}
                                                                                    {:kind :sym
                                                                                     :name "n"}]}
                                                                        {:kind :and
                                                                         :children [{:kind :sym
                                                                                     :name "a.many"}
                                                                                    {:kind "<="
                                                                                     :children [{:kind :sym
                                                                                                 :name "i"}
                                                                                                {:kind :sym
                                                                                                 :name "n"}]}]}]}]}
                                                {:kind :set
                                                 :children [{:kind :sym
                                                             :name "found"}
                                                            {:kind :sym
                                                             :name "a"}]}]}]}
                        {:kind :sym :name "found"}]}
            {:kind :fn
             :name "find-option"
             :params ["c" "flag"]
             :children [{:kind :var :name "found" :children [{:kind :nil}]}
                        {:kind :each
                         :names ["_" "o"]
                         :children [{:kind :call
                                     :children [{:kind :sym :name "ipairs"}
                                                {:kind :or
                                                 :children [{:kind :sym
                                                             :name "c.options"}
                                                            {:kind :list
                                                             :children []}]}]}
                                    {:kind :if
                                     :children [{:kind "="
                                                 :children [{:kind :sym
                                                             :name "o.flag"}
                                                            {:kind :sym
                                                             :name "flag"}]}
                                                {:kind :set
                                                 :children [{:kind :sym
                                                             :name "found"}
                                                            {:kind :sym
                                                             :name "o"}]}]}]}
                        {:kind :sym :name "found"}]}
            {:kind :fn
             :name "typed"
             :params ["kind" "word" "what"]
             :children [{:kind :let
                         :names ["value"]
                         :children [; value
                                    {:kind :call
                                     :children [{:kind :sym :name "convert"}
                                                {:kind :sym :name "kind"}
                                                {:kind :sym :name "word"}]}
                                    ; in
                                    {:kind :if
                                     :children [{:kind "="
                                                 :children [{:kind :nil}
                                                            {:kind :sym
                                                             :name "value"}]}
                                                {:kind :table
                                                 :keys ["error"]
                                                 :children [; "error"
                                                            {:kind ".."
                                                             :children [{:kind :str
                                                                         :value "invalid value '"}
                                                                        {:kind :sym
                                                                         :name "word"}
                                                                        {:kind :str
                                                                         :value "' for '"}
                                                                        {:kind :sym
                                                                         :name "what"}
                                                                        {:kind :str
                                                                         :value "': expected "}
                                                                        {:kind "."
                                                                         :children [{:kind :sym
                                                                                     :name "expected"}
                                                                                    {:kind :sym
                                                                                     :name "kind"}]}]}]}
                                                ; else
                                                {:kind :table
                                                 :keys ["value"]
                                                 :children [; "value"
                                                            {:kind :sym
                                                             :name "value"}]}]}]}]}
            {:kind :fn
             :name "parse"
             :params ["c" "words"]
             :children [{:kind :let
                         :names ["given" "positional" "found" "missing"]
                         :children [; given
                                    {:kind :table :keys [] :children []}
                                    ; positional
                                    {:kind :list :children []}
                                    ; found
                                    {:kind :table :keys [] :children []}
                                    ; missing
                                    {:kind :list :children []}
                                    ; in
                                    {:kind :var
                                     :name "current"
                                     :children [{:kind :nil}]}
                                    {:kind :var
                                     :name "rest"
                                     :children [{:kind :bool :value false}]}
                                    {:kind :var
                                     :name "err"
                                     :children [{:kind :nil}]}
                                    {:kind :var
                                     :name "help"
                                     :children [{:kind :bool :value false}]}
                                    {:kind :each
                                     :names ["_" "word"]
                                     :children [{:kind :call
                                                 :children [{:kind :sym
                                                             :name "ipairs"}
                                                            {:kind :sym
                                                             :name "words"}]}
                                                {:kind :let
                                                 :names ["eq"
                                                         "flag"
                                                         "o"
                                                         "next-slot"]
                                                 :children [; eq
                                                            {:kind :call
                                                             :children [{:kind :sym
                                                                         :name "string.find"}
                                                                        {:kind :sym
                                                                         :name "word"}
                                                                        {:kind :str
                                                                         :value "="}
                                                                        {:kind :int
                                                                         :value 1}
                                                                        {:kind :bool
                                                                         :value true}]}
                                                            ; flag
                                                            {:kind :if
                                                             :children [{:kind :and
                                                                         :children [{:kind :sym
                                                                                     :name "eq"}
                                                                                    {:kind "="
                                                                                     :children [{:kind :str
                                                                                                 :value "--"}
                                                                                                {:kind :call
                                                                                                 :children [{:kind :sym
                                                                                                             :name "string.sub"}
                                                                                                            {:kind :sym
                                                                                                             :name "word"}
                                                                                                            {:kind :int
                                                                                                             :value 1}
                                                                                                            {:kind :int
                                                                                                             :value 2}]}]}]}
                                                                        {:kind :call
                                                                         :children [{:kind :sym
                                                                                     :name "string.sub"}
                                                                                    {:kind :sym
                                                                                     :name "word"}
                                                                                    {:kind :int
                                                                                     :value 1}
                                                                                    {:kind :-
                                                                                     :children [{:kind :sym
                                                                                                 :name "eq"}
                                                                                                {:kind :int
                                                                                                 :value 1}]}]}
                                                                        ; else
                                                                        {:kind :sym
                                                                         :name "word"}]}
                                                            ; o
                                                            {:kind :if
                                                             :children [{:kind :not
                                                                         :children [{:kind :sym
                                                                                     :name "rest"}]}
                                                                        {:kind :call
                                                                         :children [{:kind :sym
                                                                                     :name "find-option"}
                                                                                    {:kind :sym
                                                                                     :name "c"}
                                                                                    {:kind :sym
                                                                                     :name "flag"}]}]}
                                                            ; next-slot
                                                            {:kind :call
                                                             :children [{:kind :sym
                                                                         :name "slot"}
                                                                        {:kind :sym
                                                                         :name "c"}
                                                                        {:kind "+"
                                                                         :children [{:kind :int
                                                                                     :value 1}
                                                                                    {:kind :length
                                                                                     :children [{:kind :sym
                                                                                                 :name "positional"}]}]}]}
                                                            ; in
                                                            {:kind :if
                                                             :children [{:kind :or
                                                                         :children [{:kind :sym
                                                                                     :name "err"}
                                                                                    {:kind :sym
                                                                                     :name "help"}]}
                                                                        {:kind :nil}
                                                                        {:kind :sym
                                                                         :name "rest"}
                                                                        {:kind :call
                                                                         :children [{:kind :sym
                                                                                     :name "table.insert"}
                                                                                    {:kind :sym
                                                                                     :name "positional"}
                                                                                    {:kind :sym
                                                                                     :name "word"}]}
                                                                        {:kind :or
                                                                         :children [{:kind "="
                                                                                     :children [{:kind :sym
                                                                                                 :name "word"}
                                                                                                {:kind :str
                                                                                                 :value "-h"}]}
                                                                                    {:kind "="
                                                                                     :children [{:kind :sym
                                                                                                 :name "word"}
                                                                                                {:kind :str
                                                                                                 :value "--help"}]}]}
                                                                        {:kind :set
                                                                         :children [{:kind :sym
                                                                                     :name "help"}
                                                                                    {:kind :bool
                                                                                     :value true}]}
                                                                        {:kind "="
                                                                         :children [{:kind :sym
                                                                                     :name "word"}
                                                                                    {:kind :str
                                                                                     :value "--"}]}
                                                                        {:kind :do
                                                                         :children [{:kind :set
                                                                                     :children [{:kind :sym
                                                                                                 :name "rest"}
                                                                                                {:kind :bool
                                                                                                 :value true}]}
                                                                                    {:kind :set
                                                                                     :children [{:kind :sym
                                                                                                 :name "current"}
                                                                                                {:kind :nil}]}]}
                                                                        {:kind :sym
                                                                         :name "o"}
                                                                        {:kind :do
                                                                         :children [{:kind :if
                                                                                     :children [{:kind :and
                                                                                                 :children [{:kind :not
                                                                                                             :children [{:kind :sym
                                                                                                                         :name "o.many"}]}
                                                                                                            {:kind "."
                                                                                                             :children [{:kind :sym
                                                                                                                         :name "given"}
                                                                                                                        {:kind :sym
                                                                                                                         :name "o.flag"}]}]}
                                                                                                {:kind :set
                                                                                                 :children [{:kind :sym
                                                                                                             :name "err"}
                                                                                                            {:kind ".."
                                                                                                             :children [{:kind :str
                                                                                                                         :value "the argument '"}
                                                                                                                        {:kind :call
                                                                                                                         :children [{:kind :sym
                                                                                                                                     :name "option-usage"}
                                                                                                                                    {:kind :sym
                                                                                                                                     :name "o"}]}
                                                                                                                        {:kind :str
                                                                                                                         :value "' cannot be used multiple times"}]}]}]}
                                                                                    {:kind :if
                                                                                     :children [{:kind "="
                                                                                                 :children [{:kind :nil}
                                                                                                            {:kind "."
                                                                                                             :children [{:kind :sym
                                                                                                                         :name "given"}
                                                                                                                        {:kind :sym
                                                                                                                         :name "o.flag"}]}]}
                                                                                                {:kind :set
                                                                                                 :children [{:kind "."
                                                                                                             :children [{:kind :sym
                                                                                                                         :name "given"}
                                                                                                                        {:kind :sym
                                                                                                                         :name "o.flag"}]}
                                                                                                            {:kind :list
                                                                                                             :children []}]}]}
                                                                                    {:kind :if
                                                                                     :children [{:kind "="
                                                                                                 :children [{:kind :sym
                                                                                                             :name "flag"}
                                                                                                            {:kind :sym
                                                                                                             :name "word"}]}
                                                                                                {:kind :set
                                                                                                 :children [{:kind :sym
                                                                                                             :name "current"}
                                                                                                            {:kind :sym
                                                                                                             :name "o"}]}
                                                                                                ; else
                                                                                                {:kind :do
                                                                                                 :children [{:kind :call
                                                                                                             :children [{:kind :sym
                                                                                                                         :name "table.insert"}
                                                                                                                        {:kind "."
                                                                                                                         :children [{:kind :sym
                                                                                                                                     :name "given"}
                                                                                                                                    {:kind :sym
                                                                                                                                     :name "o.flag"}]}
                                                                                                                        {:kind :call
                                                                                                                         :children [{:kind :sym
                                                                                                                                     :name "string.sub"}
                                                                                                                                    {:kind :sym
                                                                                                                                     :name "word"}
                                                                                                                                    {:kind "+"
                                                                                                                                     :children [{:kind :sym
                                                                                                                                                 :name "eq"}
                                                                                                                                                {:kind :int
                                                                                                                                                 :value 1}]}]}]}
                                                                                                            {:kind :set
                                                                                                             :children [{:kind :sym
                                                                                                                         :name "current"}
                                                                                                                        {:kind :nil}]}]}]}]}
                                                                        {:kind :and
                                                                         :children [{:kind :sym
                                                                                     :name "current"}
                                                                                    {:kind :not
                                                                                     :children [{:kind :call
                                                                                                 :children [{:kind :sym
                                                                                                             :name "flag?"}
                                                                                                            {:kind :sym
                                                                                                             :name "word"}]}]}]}
                                                                        {:kind :do
                                                                         :children [{:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "table.insert"}
                                                                                                {:kind "."
                                                                                                 :children [{:kind :sym
                                                                                                             :name "given"}
                                                                                                            {:kind :sym
                                                                                                             :name "current.flag"}]}
                                                                                                {:kind :sym
                                                                                                 :name "word"}]}
                                                                                    {:kind :if
                                                                                     :children [{:kind :not
                                                                                                 :children [{:kind :sym
                                                                                                             :name "current.many"}]}
                                                                                                {:kind :set
                                                                                                 :children [{:kind :sym
                                                                                                             :name "current"}
                                                                                                            {:kind :nil}]}]}]}
                                                                        {:kind :and
                                                                         :children [{:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "flag?"}
                                                                                                {:kind :sym
                                                                                                 :name "word"}]}
                                                                                    {:kind :not
                                                                                     :children [{:kind :and
                                                                                                 :children [{:kind :sym
                                                                                                             :name "next-slot"}
                                                                                                            {:kind :call
                                                                                                             :children [{:kind :sym
                                                                                                                         :name "accepts-hyphen?"}
                                                                                                                        {:kind :sym
                                                                                                                         :name "next-slot.kind"}]}]}]}]}
                                                                        {:kind :set
                                                                         :children [{:kind :sym
                                                                                     :name "err"}
                                                                                    {:kind ".."
                                                                                     :children [{:kind :str
                                                                                                 :value "unexpected argument '"}
                                                                                                {:kind :sym
                                                                                                 :name "word"}
                                                                                                {:kind :str
                                                                                                 :value "' found"}]}]}
                                                                        ; else
                                                                        {:kind :do
                                                                         :children [{:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "table.insert"}
                                                                                                {:kind :sym
                                                                                                 :name "positional"}
                                                                                                {:kind :sym
                                                                                                 :name "word"}]}
                                                                                    {:kind :set
                                                                                     :children [{:kind :sym
                                                                                                 :name "current"}
                                                                                                {:kind :nil}]}]}]}]}]}
                                    {:kind :each
                                     :names ["_" "o"]
                                     :children [{:kind :call
                                                 :children [{:kind :sym
                                                             :name "ipairs"}
                                                            {:kind :or
                                                             :children [{:kind :sym
                                                                         :name "c.options"}
                                                                        {:kind :list
                                                                         :children []}]}]}
                                                {:kind :let
                                                 :names ["words"]
                                                 :children [; words
                                                            {:kind "."
                                                             :children [{:kind :sym
                                                                         :name "given"}
                                                                        {:kind :sym
                                                                         :name "o.flag"}]}
                                                            ; in
                                                            {:kind :if
                                                             :children [{:kind :sym
                                                                         :name "err"}
                                                                        {:kind :nil}
                                                                        {:kind "="
                                                                         :children [{:kind :nil}
                                                                                    {:kind :sym
                                                                                     :name "words"}]}
                                                                        {:kind :if
                                                                         :children [{:kind :sym
                                                                                     :name "o.required"}
                                                                                    {:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "table.insert"}
                                                                                                {:kind :sym
                                                                                                 :name "missing"}
                                                                                                {:kind :call
                                                                                                 :children [{:kind :sym
                                                                                                             :name "option-usage"}
                                                                                                            {:kind :sym
                                                                                                             :name "o"}]}]}]}
                                                                        {:kind "="
                                                                         :children [{:kind :int
                                                                                     :value 0}
                                                                                    {:kind :length
                                                                                     :children [{:kind :sym
                                                                                                 :name "words"}]}]}
                                                                        {:kind :set
                                                                         :children [{:kind :sym
                                                                                     :name "err"}
                                                                                    {:kind ".."
                                                                                     :children [{:kind :str
                                                                                                 :value "a value is required for '"}
                                                                                                {:kind :call
                                                                                                 :children [{:kind :sym
                                                                                                             :name "option-usage"}
                                                                                                            {:kind :sym
                                                                                                             :name "o"}]}
                                                                                                {:kind :str
                                                                                                 :value "' but none was supplied"}]}]}
                                                                        ; else
                                                                        {:kind :let
                                                                         :names ["out"]
                                                                         :children [; out
                                                                                    {:kind :list
                                                                                     :children []}
                                                                                    ; in
                                                                                    {:kind :each
                                                                                     :names ["_"
                                                                                             "word"]
                                                                                     :children [{:kind :call
                                                                                                 :children [{:kind :sym
                                                                                                             :name "ipairs"}
                                                                                                            {:kind :sym
                                                                                                             :name "words"}]}
                                                                                                {:kind :let
                                                                                                 :names ["t"]
                                                                                                 :children [; t
                                                                                                            {:kind :call
                                                                                                             :children [{:kind :sym
                                                                                                                         :name "typed"}
                                                                                                                        {:kind :sym
                                                                                                                         :name "o.kind"}
                                                                                                                        {:kind :sym
                                                                                                                         :name "word"}
                                                                                                                        {:kind :call
                                                                                                                         :children [{:kind :sym
                                                                                                                                     :name "option-usage"}
                                                                                                                                    {:kind :sym
                                                                                                                                     :name "o"}]}]}
                                                                                                            ; in
                                                                                                            {:kind :if
                                                                                                             :children [{:kind :and
                                                                                                                         :children [{:kind "="
                                                                                                                                     :children [{:kind :nil}
                                                                                                                                                {:kind :sym
                                                                                                                                                 :name "err"}]}
                                                                                                                                    {:kind :sym
                                                                                                                                     :name "t.error"}]}
                                                                                                                        {:kind :set
                                                                                                                         :children [{:kind :sym
                                                                                                                                     :name "err"}
                                                                                                                                    {:kind :sym
                                                                                                                                     :name "t.error"}]}]}
                                                                                                            {:kind :call
                                                                                                             :children [{:kind :sym
                                                                                                                         :name "table.insert"}
                                                                                                                        {:kind :sym
                                                                                                                         :name "out"}
                                                                                                                        {:kind :sym
                                                                                                                         :name "t.value"}]}]}]}
                                                                                    {:kind :set
                                                                                     :children [{:kind "."
                                                                                                 :children [{:kind :sym
                                                                                                             :name "found"}
                                                                                                            {:kind :sym
                                                                                                             :name "o.key"}]}
                                                                                                {:kind :if
                                                                                                 :children [{:kind :sym
                                                                                                             :name "o.many"}
                                                                                                            {:kind :sym
                                                                                                             :name "out"}
                                                                                                            ; else
                                                                                                            {:kind "."
                                                                                                             :children [{:kind :sym
                                                                                                                         :name "out"}
                                                                                                                        {:kind :int
                                                                                                                         :value 1}]}]}]}]}]}]}]}
                                    {:kind :var
                                     :name "k"
                                     :children [{:kind :int :value 1}]}
                                    {:kind :each
                                     :names ["_" "a"]
                                     :children [{:kind :call
                                                 :children [{:kind :sym
                                                             :name "ipairs"}
                                                            {:kind :or
                                                             :children [{:kind :sym
                                                                         :name "c.args"}
                                                                        {:kind :list
                                                                         :children []}]}]}
                                                {:kind :if
                                                 :children [{:kind :sym
                                                             :name "a.many"}
                                                            {:kind :let
                                                             :names ["out"]
                                                             :children [; out
                                                                        {:kind :list
                                                                         :children []}
                                                                        ; in
                                                                        {:kind :for
                                                                         :name "i"
                                                                         :children [{:kind :sym
                                                                                     :name "k"}
                                                                                    {:kind :length
                                                                                     :children [{:kind :sym
                                                                                                 :name "positional"}]}
                                                                                    {:kind :int
                                                                                     :value 1}
                                                                                    {:kind :let
                                                                                     :names ["t"]
                                                                                     :children [; t
                                                                                                {:kind :call
                                                                                                 :children [{:kind :sym
                                                                                                             :name "typed"}
                                                                                                            {:kind :sym
                                                                                                             :name "a.kind"}
                                                                                                            {:kind "."
                                                                                                             :children [{:kind :sym
                                                                                                                         :name "positional"}
                                                                                                                        {:kind :sym
                                                                                                                         :name "i"}]}
                                                                                                            {:kind :call
                                                                                                             :children [{:kind :sym
                                                                                                                         :name "arg-usage"}
                                                                                                                        {:kind :sym
                                                                                                                         :name "a"}]}]}
                                                                                                ; in
                                                                                                {:kind :if
                                                                                                 :children [{:kind :and
                                                                                                             :children [{:kind "="
                                                                                                                         :children [{:kind :nil}
                                                                                                                                    {:kind :sym
                                                                                                                                     :name "err"}]}
                                                                                                                        {:kind :sym
                                                                                                                         :name "t.error"}]}
                                                                                                            {:kind :set
                                                                                                             :children [{:kind :sym
                                                                                                                         :name "err"}
                                                                                                                        {:kind :sym
                                                                                                                         :name "t.error"}]}]}
                                                                                                {:kind :call
                                                                                                 :children [{:kind :sym
                                                                                                             :name "table.insert"}
                                                                                                            {:kind :sym
                                                                                                             :name "out"}
                                                                                                            {:kind :sym
                                                                                                             :name "t.value"}]}]}]}
                                                                        {:kind :set
                                                                         :children [{:kind :sym
                                                                                     :name "k"}
                                                                                    {:kind "+"
                                                                                     :children [{:kind :int
                                                                                                 :value 1}
                                                                                                {:kind :length
                                                                                                 :children [{:kind :sym
                                                                                                             :name "positional"}]}]}]}
                                                                        {:kind :if
                                                                         :children [{:kind "="
                                                                                     :children [{:kind :int
                                                                                                 :value 0}
                                                                                                {:kind :length
                                                                                                 :children [{:kind :sym
                                                                                                             :name "out"}]}]}
                                                                                    {:kind :if
                                                                                     :children [{:kind "<"
                                                                                                 :children [{:kind :int
                                                                                                             :value 0}
                                                                                                            {:kind :sym
                                                                                                             :name "a.least"}]}
                                                                                                {:kind :call
                                                                                                 :children [{:kind :sym
                                                                                                             :name "table.insert"}
                                                                                                            {:kind :sym
                                                                                                             :name "missing"}
                                                                                                            {:kind :call
                                                                                                             :children [{:kind :sym
                                                                                                                         :name "arg-usage"}
                                                                                                                        {:kind :sym
                                                                                                                         :name "a"}]}]}]}
                                                                                    {:kind "<"
                                                                                     :children [{:kind :length
                                                                                                 :children [{:kind :sym
                                                                                                             :name "out"}]}
                                                                                                {:kind :sym
                                                                                                 :name "a.least"}]}
                                                                                    {:kind :if
                                                                                     :children [{:kind "="
                                                                                                 :children [{:kind :nil}
                                                                                                            {:kind :sym
                                                                                                             :name "err"}]}
                                                                                                {:kind :set
                                                                                                 :children [{:kind :sym
                                                                                                             :name "err"}
                                                                                                            {:kind ".."
                                                                                                             :children [{:kind :sym
                                                                                                                         :name "a.least"}
                                                                                                                        {:kind :str
                                                                                                                         :value " values required by '"}
                                                                                                                        {:kind :call
                                                                                                                         :children [{:kind :sym
                                                                                                                                     :name "arg-usage"}
                                                                                                                                    {:kind :sym
                                                                                                                                     :name "a"}]}
                                                                                                                        {:kind :str
                                                                                                                         :value "'; only "}
                                                                                                                        {:kind :length
                                                                                                                         :children [{:kind :sym
                                                                                                                                     :name "out"}]}
                                                                                                                        {:kind :str
                                                                                                                         :value " was provided"}]}]}]}]}
                                                                        {:kind :set
                                                                         :children [{:kind "."
                                                                                     :children [{:kind :sym
                                                                                                 :name "found"}
                                                                                                {:kind :sym
                                                                                                 :name "a.key"}]}
                                                                                    {:kind :sym
                                                                                     :name "out"}]}]}
                                                            ; else
                                                            {:kind :let
                                                             :names ["word"]
                                                             :children [; word
                                                                        {:kind "."
                                                                         :children [{:kind :sym
                                                                                     :name "positional"}
                                                                                    {:kind :sym
                                                                                     :name "k"}]}
                                                                        ; in
                                                                        {:kind :if
                                                                         :children [{:kind "="
                                                                                     :children [{:kind :nil}
                                                                                                {:kind :sym
                                                                                                 :name "word"}]}
                                                                                    {:kind :if
                                                                                     :children [{:kind :not
                                                                                                 :children [{:kind :sym
                                                                                                             :name "a.optional"}]}
                                                                                                {:kind :call
                                                                                                 :children [{:kind :sym
                                                                                                             :name "table.insert"}
                                                                                                            {:kind :sym
                                                                                                             :name "missing"}
                                                                                                            {:kind :call
                                                                                                             :children [{:kind :sym
                                                                                                                         :name "arg-usage"}
                                                                                                                        {:kind :sym
                                                                                                                         :name "a"}]}]}]}
                                                                                    ; else
                                                                                    {:kind :let
                                                                                     :names ["t"]
                                                                                     :children [; t
                                                                                                {:kind :call
                                                                                                 :children [{:kind :sym
                                                                                                             :name "typed"}
                                                                                                            {:kind :sym
                                                                                                             :name "a.kind"}
                                                                                                            {:kind :sym
                                                                                                             :name "word"}
                                                                                                            {:kind :call
                                                                                                             :children [{:kind :sym
                                                                                                                         :name "arg-usage"}
                                                                                                                        {:kind :sym
                                                                                                                         :name "a"}]}]}
                                                                                                ; in
                                                                                                {:kind :if
                                                                                                 :children [{:kind :and
                                                                                                             :children [{:kind "="
                                                                                                                         :children [{:kind :nil}
                                                                                                                                    {:kind :sym
                                                                                                                                     :name "err"}]}
                                                                                                                        {:kind :sym
                                                                                                                         :name "t.error"}]}
                                                                                                            {:kind :set
                                                                                                             :children [{:kind :sym
                                                                                                                         :name "err"}
                                                                                                                        {:kind :sym
                                                                                                                         :name "t.error"}]}]}
                                                                                                {:kind :set
                                                                                                 :children [{:kind "."
                                                                                                             :children [{:kind :sym
                                                                                                                         :name "found"}
                                                                                                                        {:kind :sym
                                                                                                                         :name "a.key"}]}
                                                                                                            {:kind :sym
                                                                                                             :name "t.value"}]}]}]}
                                                                        {:kind :set
                                                                         :children [{:kind :sym
                                                                                     :name "k"}
                                                                                    {:kind "+"
                                                                                     :children [{:kind :sym
                                                                                                 :name "k"}
                                                                                                {:kind :int
                                                                                                 :value 1}]}]}]}]}]}
                                    {:kind :if
                                     :children [{:kind :and
                                                 :children [{:kind "="
                                                             :children [{:kind :nil}
                                                                        {:kind :sym
                                                                         :name "err"}]}
                                                            {:kind "<="
                                                             :children [{:kind :sym
                                                                         :name "k"}
                                                                        {:kind :length
                                                                         :children [{:kind :sym
                                                                                     :name "positional"}]}]}]}
                                                {:kind :set
                                                 :children [{:kind :sym
                                                             :name "err"}
                                                            {:kind ".."
                                                             :children [{:kind :str
                                                                         :value "unexpected argument '"}
                                                                        {:kind "."
                                                                         :children [{:kind :sym
                                                                                     :name "positional"}
                                                                                    {:kind :sym
                                                                                     :name "k"}]}
                                                                        {:kind :str
                                                                         :value "' found"}]}]}]}
                                    {:kind :if
                                     :children [{:kind :and
                                                 :children [{:kind "="
                                                             :children [{:kind :nil}
                                                                        {:kind :sym
                                                                         :name "err"}]}
                                                            {:kind "<"
                                                             :children [{:kind :int
                                                                         :value 0}
                                                                        {:kind :length
                                                                         :children [{:kind :sym
                                                                                     :name "missing"}]}]}]}
                                                {:kind :set
                                                 :children [{:kind :sym
                                                             :name "err"}
                                                            {:kind ".."
                                                             :children [{:kind :str
                                                                         :value "the following required arguments were not provided:\n  "}
                                                                        {:kind :call
                                                                         :children [{:kind :sym
                                                                                     :name "table.concat"}
                                                                                    {:kind :sym
                                                                                     :name "missing"}
                                                                                    {:kind :str
                                                                                     :value "\n  "}]}]}]}]}
                                    {:kind :if
                                     :children [{:kind :sym :name "help"}
                                                {:kind :table
                                                 :keys ["help"]
                                                 :children [; "help"
                                                            {:kind :bool
                                                             :value true}]}
                                                {:kind :sym :name "err"}
                                                {:kind :table
                                                 :keys ["error"]
                                                 :children [; "error"
                                                            {:kind :sym
                                                             :name "err"}]}
                                                ; else
                                                {:kind :table
                                                 :keys ["args"]
                                                 :children [; "args"
                                                            {:kind :sym
                                                             :name "found"}]}]}]}]}
            {:kind :fn
             :name "leaf"
             :params ["kind" "field"]
             :children [{:kind :fn
                         :params ["s" "a"]
                         :children [{:kind :let
                                     :names ["node"]
                                     :children [; node
                                                {:kind :table
                                                 :keys ["kind"]
                                                 :children [; "kind"
                                                            {:kind :sym
                                                             :name "kind"}]}
                                                ; in
                                                {:kind :set
                                                 :children [{:kind "."
                                                             :children [{:kind :sym
                                                                         :name "node"}
                                                                        {:kind :sym
                                                                         :name "field"}]}
                                                            {:kind :sym
                                                             :name "a.value"}]}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "insert-new"}
                                                            {:kind :sym
                                                             :name "s"}
                                                            {:kind :table
                                                             :keys ["node"]
                                                             :children [; "node"
                                                                        {:kind :sym
                                                                         :name "node"}]}]}]}]}]}
            {:kind :fn
             :name "parent-of"
             :params ["kind" "key"]
             :children [{:kind :fn
                         :params ["s" "a"]
                         :children [{:kind :call
                                     :children [{:kind :sym :name "insert-new"}
                                                {:kind :sym :name "s"}
                                                {:kind :table
                                                 :keys ["node" "ids"]
                                                 :children [; "node"
                                                            {:kind :table
                                                             :keys ["kind"]
                                                             :children [; "kind"
                                                                        {:kind :sym
                                                                         :name "kind"}]}
                                                            ; "ids"
                                                            {:kind "."
                                                             :children [{:kind :sym
                                                                         :name "a"}
                                                                        {:kind :sym
                                                                         :name "key"}]}]}]}]}]}
            {:kind :local
             :name "program-roots"
             :children [{:kind :table
                         :keys ["key" "label" "kind" "many" "least" "help"]
                         :children [; "key"
                                    {:kind :str :value "entity-ids"}
                                    ; "label"
                                    {:kind :str :value "ENTITY_ID"}
                                    ; "kind"
                                    {:kind :str :value "id"}
                                    ; "many"
                                    {:kind :bool :value true}
                                    ; "least"
                                    {:kind :int :value 1}
                                    ; "help"
                                    {:kind :str
                                     :value "The roots of the programs, printed in this order"}]}]}
            {:kind :local
             :name "groups"
             :children [{:kind :list
                         :children [{:kind :table
                                     :keys ["title" "commands"]
                                     :children [; "title"
                                                {:kind :str
                                                 :value "Read the store"}
                                                ; "commands"
                                                {:kind :list
                                                 :children [{:kind :table
                                                             :keys ["name"
                                                                    "summary"
                                                                    "about"
                                                                    "args"
                                                                    "run"]
                                                             :children [; "name"
                                                                        {:kind :str
                                                                         :value "export"}
                                                                        ; "summary"
                                                                        {:kind :str
                                                                         :value "Print an entity's subtree as an export file, a Fennel table literal"}
                                                                        ; "about"
                                                                        {:kind :str
                                                                         :value "Each node is a table of its :kind, its fields, and its :children, laid out by fnlfmt, with a comment naming each value of a let and each entry of a table. `al import` reads it back as the same tree."}
                                                                        ; "args"
                                                                        {:kind :list
                                                                         :children [{:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "arg"}
                                                                                                {:kind :str
                                                                                                 :value "entity-id"}
                                                                                                {:kind :str
                                                                                                 :value "id"}
                                                                                                {:kind :str
                                                                                                 :value "The root of the subtree"}]}]}
                                                                        ; "run"
                                                                        {:kind :fn
                                                                         :params ["s"
                                                                                  "a"]
                                                                         :children [{:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "print-line"}
                                                                                                {:kind :call
                                                                                                 :children [{:kind :sym
                                                                                                             :name "formatted"}
                                                                                                            {:kind :call
                                                                                                             :children [{:kind :call
                                                                                                                         :children [{:kind :sym
                                                                                                                                     :name "require"}
                                                                                                                                    {:kind :str
                                                                                                                                     :value "export"}]}
                                                                                                                        {:kind :call
                                                                                                                         :children [{:kind :sym
                                                                                                                                     :name "store.load"}
                                                                                                                                    {:kind :sym
                                                                                                                                     :name "s"}
                                                                                                                                    {:kind :sym
                                                                                                                                     :name "a.entity-id"}]}]}]}]}]}]}
                                                            {:kind :table
                                                             :keys ["name"
                                                                    "summary"
                                                                    "about"
                                                                    "args"
                                                                    "options"
                                                                    "run"]
                                                             :children [; "name"
                                                                        {:kind :str
                                                                         :value "tree"}
                                                                        ; "summary"
                                                                        {:kind :str
                                                                         :value "Print a subtree one node per line, each with its entity ID"}
                                                                        ; "about"
                                                                        {:kind :str
                                                                         :value "Each line is the node's ID, then the node indented two spaces per level after its 1-based position in its parent, then its kind and fields. A let's values and body also show the name they bind or `body`, and a table's values their key: `10   1 fact: fn fact [n]`."}
                                                                        ; "args"
                                                                        {:kind :list
                                                                         :children [{:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "arg"}
                                                                                                {:kind :str
                                                                                                 :value "entity-id"}
                                                                                                {:kind :str
                                                                                                 :value "id"}
                                                                                                {:kind :str
                                                                                                 :value "The root of the subtree"}]}]}
                                                                        ; "options"
                                                                        {:kind :list
                                                                         :children [{:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "option"}
                                                                                                {:kind :str
                                                                                                 :value "--depth"}
                                                                                                {:kind :str
                                                                                                 :value "depth"}
                                                                                                {:kind :str
                                                                                                 :value "Leave out nodes more than this many levels below the root, and end a node whose children are left out with `...`"}]}]}
                                                                        ; "run"
                                                                        {:kind :fn
                                                                         :params ["s"
                                                                                  "a"]
                                                                         :children [{:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "print-line"}
                                                                                                {:kind :call
                                                                                                 :children [{:kind :call
                                                                                                             :children [{:kind :sym
                                                                                                                         :name "require"}
                                                                                                                        {:kind :str
                                                                                                                         :value "outline"}]}
                                                                                                            {:kind :table
                                                                                                             :keys ["tree"
                                                                                                                    "max-depth"]
                                                                                                             :children [; "tree"
                                                                                                                        {:kind :call
                                                                                                                         :children [{:kind :sym
                                                                                                                                     :name "store.load"}
                                                                                                                                    {:kind :sym
                                                                                                                                     :name "s"}
                                                                                                                                    {:kind :sym
                                                                                                                                     :name "a.entity-id"}]}
                                                                                                                        ; "max-depth"
                                                                                                                        {:kind :sym
                                                                                                                         :name "a.depth"}]}]}]}]}]}
                                                            {:kind :table
                                                             :keys ["name"
                                                                    "summary"
                                                                    "about"
                                                                    "args"
                                                                    "run"]
                                                             :children [; "name"
                                                                        {:kind :str
                                                                         :value "path"}
                                                                        ; "summary"
                                                                        {:kind :str
                                                                         :value "Print the chain of ancestors from the root down to an entity"}
                                                                        ; "about"
                                                                        {:kind :str
                                                                         :value "Lines are as `tree` prints them, one level deeper each: the ID, then the node's position in the line above, then the node. A line's position and the ID on the line above it are the PARENT and POSITION that `set-child` takes. A node with several parents prints a chain for each, headed `path N of M`, up to 20 chains."}
                                                                        ; "args"
                                                                        {:kind :list
                                                                         :children [{:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "arg"}
                                                                                                {:kind :str
                                                                                                 :value "entity-id"}
                                                                                                {:kind :str
                                                                                                 :value "id"}
                                                                                                {:kind :str
                                                                                                 :value "The entity to trace"}]}]}
                                                                        ; "run"
                                                                        {:kind :fn
                                                                         :params ["s"
                                                                                  "a"]
                                                                         :children [{:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "print-line"}
                                                                                                {:kind :call
                                                                                                 :children [{:kind :call
                                                                                                             :children [{:kind :sym
                                                                                                                         :name "require"}
                                                                                                                        {:kind :str
                                                                                                                         :value "outline"}]}
                                                                                                            {:kind :call
                                                                                                             :children [{:kind :sym
                                                                                                                         :name "store.chains"}
                                                                                                                        {:kind :sym
                                                                                                                         :name "s"}
                                                                                                                        {:kind :sym
                                                                                                                         :name "a.entity-id"}]}]}]}]}]}
                                                            {:kind :table
                                                             :keys ["name"
                                                                    "summary"
                                                                    "about"
                                                                    "args"
                                                                    "run"]
                                                             :children [; "name"
                                                                        {:kind :str
                                                                         :value "count"}
                                                                        ; "summary"
                                                                        {:kind :str
                                                                         :value "Print how many nodes of each kind are in a subtree"}
                                                                        ; "about"
                                                                        {:kind :str
                                                                         :value "One line per kind in the subtree, the root included, as the kind, a space, and the number, sorted by kind name in byte order. A node that appears in several places counts once for each, as `tree` prints a line for each."}
                                                                        ; "args"
                                                                        {:kind :list
                                                                         :children [{:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "arg"}
                                                                                                {:kind :str
                                                                                                 :value "entity-id"}
                                                                                                {:kind :str
                                                                                                 :value "id"}
                                                                                                {:kind :str
                                                                                                 :value "The root of the subtree"}]}]}
                                                                        ; "run"
                                                                        {:kind :fn
                                                                         :params ["s"
                                                                                  "a"]
                                                                         :children [{:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "print-line"}
                                                                                                {:kind :call
                                                                                                 :children [{:kind :call
                                                                                                             :children [{:kind :sym
                                                                                                                         :name "require"}
                                                                                                                        {:kind :str
                                                                                                                         :value "outline"}]}
                                                                                                            {:kind :table
                                                                                                             :keys ["count"]
                                                                                                             :children [; "count"
                                                                                                                        {:kind :call
                                                                                                                         :children [{:kind :sym
                                                                                                                                     :name "store.load"}
                                                                                                                                    {:kind :sym
                                                                                                                                     :name "s"}
                                                                                                                                    {:kind :sym
                                                                                                                                     :name "a.entity-id"}]}]}]}]}]}]}
                                                            {:kind :table
                                                             :keys ["name"
                                                                    "summary"
                                                                    "about"
                                                                    "args"
                                                                    "run"]
                                                             :children [; "name"
                                                                        {:kind :str
                                                                         :value "parents"}
                                                                        ; "summary"
                                                                        {:kind :str
                                                                         :value "Print each place an entity is a child, as PARENT-ID POSITION"}
                                                                        ; "about"
                                                                        {:kind :str
                                                                         :value "One line per place, ordered by parent then position. A root prints nothing."}
                                                                        ; "args"
                                                                        {:kind :list
                                                                         :children [{:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "arg"}
                                                                                                {:kind :str
                                                                                                 :value "entity-id"}
                                                                                                {:kind :str
                                                                                                 :value "id"}
                                                                                                {:kind :str
                                                                                                 :value "The entity to look up"}]}]}
                                                                        ; "run"
                                                                        {:kind :fn
                                                                         :params ["s"
                                                                                  "a"]
                                                                         :children [{:kind :each
                                                                                     :names ["_"
                                                                                             "parent"]
                                                                                     :children [{:kind :call
                                                                                                 :children [{:kind :sym
                                                                                                             :name "ipairs"}
                                                                                                            {:kind :call
                                                                                                             :children [{:kind :sym
                                                                                                                         :name "store.parents"}
                                                                                                                        {:kind :sym
                                                                                                                         :name "s"}
                                                                                                                        {:kind :sym
                                                                                                                         :name "a.entity-id"}]}]}
                                                                                                {:kind :call
                                                                                                 :children [{:kind :sym
                                                                                                             :name "io.write"}
                                                                                                            {:kind "."
                                                                                                             :children [{:kind :sym
                                                                                                                         :name "parent"}
                                                                                                                        {:kind :int
                                                                                                                         :value 1}]}
                                                                                                            {:kind :str
                                                                                                             :value " "}
                                                                                                            {:kind "."
                                                                                                             :children [{:kind :sym
                                                                                                                         :name "parent"}
                                                                                                                        {:kind :int
                                                                                                                         :value 2}]}
                                                                                                            {:kind :str
                                                                                                             :value "\n"}]}]}
                                                                                    {:kind :int
                                                                                     :value 0}]}]}
                                                            {:kind :table
                                                             :keys ["name"
                                                                    "summary"
                                                                    "args"
                                                                    "run"]
                                                             :children [; "name"
                                                                        {:kind :str
                                                                         :value "compile"}
                                                                        ; "summary"
                                                                        {:kind :str
                                                                         :value "Compile an entity to a Fennel expression with the seed compiler"}
                                                                        ; "args"
                                                                        {:kind :list
                                                                         :children [{:kind :sym
                                                                                     :name "program-roots"}]}
                                                                        ; "run"
                                                                        {:kind :fn
                                                                         :params ["s"
                                                                                  "a"]
                                                                         :children [{:kind :each
                                                                                     :names ["_"
                                                                                             "id"]
                                                                                     :children [{:kind :call
                                                                                                 :children [{:kind :sym
                                                                                                             :name "ipairs"}
                                                                                                            {:kind :sym
                                                                                                             :name "a.entity-ids"}]}
                                                                                                {:kind :call
                                                                                                 :children [{:kind :sym
                                                                                                             :name "print-line"}
                                                                                                            {:kind :call
                                                                                                             :children [{:kind :call
                                                                                                                         :children [{:kind :sym
                                                                                                                                     :name "require"}
                                                                                                                                    {:kind :str
                                                                                                                                     :value "seed"}]}
                                                                                                                        {:kind :call
                                                                                                                         :children [{:kind :sym
                                                                                                                                     :name "store.load"}
                                                                                                                                    {:kind :sym
                                                                                                                                     :name "s"}
                                                                                                                                    {:kind :sym
                                                                                                                                     :name "id"}]}]}]}]}
                                                                                    {:kind :int
                                                                                     :value 0}]}]}
                                                            {:kind :table
                                                             :keys ["name"
                                                                    "summary"
                                                                    "about"
                                                                    "args"
                                                                    "run"]
                                                             :children [; "name"
                                                                        {:kind :str
                                                                         :value "show"}
                                                                        ; "summary"
                                                                        {:kind :str
                                                                         :value "Print an entity as Fennel for humans to read, with the show program"}
                                                                        ; "about"
                                                                        {:kind :str
                                                                         :value "Each kind shows as the Fennel it compiles to, laid out by fnlfmt, so the text runs to the same value as `al compile`'s."}
                                                                        ; "args"
                                                                        {:kind :list
                                                                         :children [{:kind :sym
                                                                                     :name "program-roots"}]}
                                                                        ; "run"
                                                                        {:kind :fn
                                                                         :params ["s"
                                                                                  "a"]
                                                                         :children [{:kind :each
                                                                                     :names ["_"
                                                                                             "id"]
                                                                                     :children [{:kind :call
                                                                                                 :children [{:kind :sym
                                                                                                             :name "ipairs"}
                                                                                                            {:kind :sym
                                                                                                             :name "a.entity-ids"}]}
                                                                                                {:kind :call
                                                                                                 :children [{:kind :sym
                                                                                                             :name "print-line"}
                                                                                                            {:kind :call
                                                                                                             :children [{:kind :sym
                                                                                                                         :name "formatted"}
                                                                                                                        {:kind :call
                                                                                                                         :children [{:kind :call
                                                                                                                                     :children [{:kind :sym
                                                                                                                                                 :name "require"}
                                                                                                                                                {:kind :str
                                                                                                                                                 :value "show"}]}
                                                                                                                                    {:kind :call
                                                                                                                                     :children [{:kind :sym
                                                                                                                                                 :name "store.load"}
                                                                                                                                                {:kind :sym
                                                                                                                                                 :name "s"}
                                                                                                                                                {:kind :sym
                                                                                                                                                 :name "id"}]}]}]}]}]}
                                                                                    {:kind :int
                                                                                     :value 0}]}]}]}]}
                                    {:kind :table
                                     :keys ["title" "commands"]
                                     :children [; "title"
                                                {:kind :str
                                                 :value "Build trees"}
                                                ; "commands"
                                                {:kind :list
                                                 :children [{:kind :table
                                                             :keys ["name"
                                                                    "summary"
                                                                    "about"
                                                                    "args"
                                                                    "run"]
                                                             :children [; "name"
                                                                        {:kind :str
                                                                         :value "import"}
                                                                        ; "summary"
                                                                        {:kind :str
                                                                         :value "Insert a tree from an `al export` file and print the root's entity ID"}
                                                                        ; "about"
                                                                        {:kind :str
                                                                         :value "The file is read with Fennel's reader, which doesn't run it, and holds one tree of tables, sequences, strings, integers, and booleans, as `al export` writes it. The checker checks the whole tree first, so a bad file inserts nothing, and the error names the path from the root to the node. Nodes are inserted children first, left to right."}
                                                                        ; "args"
                                                                        {:kind :list
                                                                         :children [{:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "arg"}
                                                                                                {:kind :str
                                                                                                 :value "file"}
                                                                                                {:kind :str
                                                                                                 :value "file"}
                                                                                                {:kind :str
                                                                                                 :value "The file to read, or `-` for stdin"}]}]}
                                                                        ; "run"
                                                                        {:kind :fn
                                                                         :params ["s"
                                                                                  "a"]
                                                                         :children [{:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "import"}
                                                                                                {:kind :sym
                                                                                                 :name "s"}
                                                                                                {:kind :sym
                                                                                                 :name "a.file"}]}]}]}
                                                            {:kind :table
                                                             :keys ["name"
                                                                    "summary"
                                                                    "args"
                                                                    "run"]
                                                             :children [; "name"
                                                                        {:kind :str
                                                                         :value "insert-literal"}
                                                                        ; "summary"
                                                                        {:kind :str
                                                                         :value "Insert an int and print its entity ID"}
                                                                        ; "args"
                                                                        {:kind :list
                                                                         :children [{:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "arg"}
                                                                                                {:kind :str
                                                                                                 :value "value"}
                                                                                                {:kind :str
                                                                                                 :value "int"}
                                                                                                {:kind :str
                                                                                                 :value "The integer"}]}]}
                                                                        ; "run"
                                                                        {:kind :call
                                                                         :children [{:kind :sym
                                                                                     :name "leaf"}
                                                                                    {:kind :str
                                                                                     :value "int"}
                                                                                    {:kind :str
                                                                                     :value "value"}]}]}
                                                            {:kind :table
                                                             :keys ["name"
                                                                    "summary"
                                                                    "args"
                                                                    "run"]
                                                             :children [; "name"
                                                                        {:kind :str
                                                                         :value "insert-bool"}
                                                                        ; "summary"
                                                                        {:kind :str
                                                                         :value "Insert a bool and print its entity ID"}
                                                                        ; "args"
                                                                        {:kind :list
                                                                         :children [{:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "arg"}
                                                                                                {:kind :str
                                                                                                 :value "value"}
                                                                                                {:kind :str
                                                                                                 :value "bool"}
                                                                                                {:kind :str
                                                                                                 :value "true or false"}]}]}
                                                                        ; "run"
                                                                        {:kind :call
                                                                         :children [{:kind :sym
                                                                                     :name "leaf"}
                                                                                    {:kind :str
                                                                                     :value "bool"}
                                                                                    {:kind :str
                                                                                     :value "value"}]}]}
                                                            {:kind :table
                                                             :keys ["name"
                                                                    "summary"
                                                                    "about"
                                                                    "args"
                                                                    "run"]
                                                             :children [; "name"
                                                                        {:kind :str
                                                                         :value "insert-string"}
                                                                        ; "summary"
                                                                        {:kind :str
                                                                         :value "Insert a str and print its entity ID"}
                                                                        ; "about"
                                                                        {:kind :str
                                                                         :value "The text is stored as given, quotes, backslashes, and newlines included."}
                                                                        ; "args"
                                                                        {:kind :list
                                                                         :children [{:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "arg"}
                                                                                                {:kind :str
                                                                                                 :value "value"}
                                                                                                {:kind :str
                                                                                                 :value "text"}
                                                                                                {:kind :str
                                                                                                 :value "The text"}]}]}
                                                                        ; "run"
                                                                        {:kind :call
                                                                         :children [{:kind :sym
                                                                                     :name "leaf"}
                                                                                    {:kind :str
                                                                                     :value "str"}
                                                                                    {:kind :str
                                                                                     :value "value"}]}]}
                                                            {:kind :table
                                                             :keys ["name"
                                                                    "summary"
                                                                    "run"]
                                                             :children [; "name"
                                                                        {:kind :str
                                                                         :value "insert-nil"}
                                                                        ; "summary"
                                                                        {:kind :str
                                                                         :value "Insert nil and print its entity ID"}
                                                                        ; "run"
                                                                        {:kind :fn
                                                                         :params ["s"
                                                                                  "a"]
                                                                         :children [{:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "insert-new"}
                                                                                                {:kind :sym
                                                                                                 :name "s"}
                                                                                                {:kind :table
                                                                                                 :keys ["node"]
                                                                                                 :children [; "node"
                                                                                                            {:kind :table
                                                                                                             :keys ["kind"]
                                                                                                             :children [; "kind"
                                                                                                                        {:kind :str
                                                                                                                         :value "nil"}]}]}]}]}]}
                                                            {:kind :table
                                                             :keys ["name"
                                                                    "summary"
                                                                    "about"
                                                                    "args"
                                                                    "run"]
                                                             :children [; "name"
                                                                        {:kind :str
                                                                         :value "insert-sym"}
                                                                        ; "summary"
                                                                        {:kind :str
                                                                         :value "Insert a sym and print its entity ID: n, or table.insert"}
                                                                        ; "about"
                                                                        {:kind :str
                                                                         :value "A symbol refers to whatever binds it: a parameter, a let, local, or var, or a Lua global such as tostring or table.insert. Each field starts with a letter or _ and has letters, digits, and _-!?*+<>=/%, with . between the fields of a multi-symbol. Fennel's special forms, macros, and literals are refused."}
                                                                        ; "args"
                                                                        {:kind :list
                                                                         :children [{:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "arg"}
                                                                                                {:kind :str
                                                                                                 :value "value"}
                                                                                                {:kind :str
                                                                                                 :value "name"}
                                                                                                {:kind :str
                                                                                                 :value "The symbol, such as `acc` or `string.format`"}]}]}
                                                                        ; "run"
                                                                        {:kind :call
                                                                         :children [{:kind :sym
                                                                                     :name "leaf"}
                                                                                    {:kind :str
                                                                                     :value "sym"}
                                                                                    {:kind :str
                                                                                     :value "name"}]}]}
                                                            {:kind :table
                                                             :keys ["name"
                                                                    "summary"
                                                                    "args"
                                                                    "run"]
                                                             :children [; "name"
                                                                        {:kind :str
                                                                         :value "insert-list"}
                                                                        ; "summary"
                                                                        {:kind :str
                                                                         :value "Insert a list and print its entity ID: [elements...]"}
                                                                        ; "args"
                                                                        {:kind :list
                                                                         :children [{:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "many"}
                                                                                                {:kind :str
                                                                                                 :value "elements"}
                                                                                                {:kind :str
                                                                                                 :value "id"}
                                                                                                {:kind :int
                                                                                                 :value 0}
                                                                                                {:kind :str
                                                                                                 :value "The elements' entity IDs, in order; none makes an empty list"}]}]}
                                                                        ; "run"
                                                                        {:kind :call
                                                                         :children [{:kind :sym
                                                                                     :name "parent-of"}
                                                                                    {:kind :str
                                                                                     :value "list"}
                                                                                    {:kind :str
                                                                                     :value "elements"}]}]}
                                                            {:kind :table
                                                             :keys ["name"
                                                                    "summary"
                                                                    "about"
                                                                    "args"
                                                                    "run"]
                                                             :children [; "name"
                                                                        {:kind :str
                                                                         :value "insert-table"}
                                                                        ; "summary"
                                                                        {:kind :str
                                                                         :value "Insert a key-value table and print its entity ID: {:key value ...}"}
                                                                        ; "about"
                                                                        {:kind :str
                                                                         :value "Keys are any strings and must differ. Each entry splits at its last `=`, so a key may hold `=`."}
                                                                        ; "args"
                                                                        {:kind :list
                                                                         :children [{:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "many"}
                                                                                                {:kind :str
                                                                                                 :value "entries"}
                                                                                                {:kind :str
                                                                                                 :value "entry"}
                                                                                                {:kind :int
                                                                                                 :value 0}
                                                                                                {:kind :str
                                                                                                 :value "Entries as KEY=ID, such as `kind=4`, in order"}]}]}
                                                                        ; "run"
                                                                        {:kind :fn
                                                                         :params ["s"
                                                                                  "a"]
                                                                         :children [{:kind :let
                                                                                     :names ["keys"
                                                                                             "ids"]
                                                                                     :children [; keys
                                                                                                {:kind :list
                                                                                                 :children []}
                                                                                                ; ids
                                                                                                {:kind :list
                                                                                                 :children []}
                                                                                                ; in
                                                                                                {:kind :each
                                                                                                 :names ["_"
                                                                                                         "e"]
                                                                                                 :children [{:kind :call
                                                                                                             :children [{:kind :sym
                                                                                                                         :name "ipairs"}
                                                                                                                        {:kind :sym
                                                                                                                         :name "a.entries"}]}
                                                                                                            {:kind :call
                                                                                                             :children [{:kind :sym
                                                                                                                         :name "table.insert"}
                                                                                                                        {:kind :sym
                                                                                                                         :name "keys"}
                                                                                                                        {:kind :sym
                                                                                                                         :name "e.name"}]}
                                                                                                            {:kind :call
                                                                                                             :children [{:kind :sym
                                                                                                                         :name "table.insert"}
                                                                                                                        {:kind :sym
                                                                                                                         :name "ids"}
                                                                                                                        {:kind :sym
                                                                                                                         :name "e.id"}]}]}
                                                                                                {:kind :call
                                                                                                 :children [{:kind :sym
                                                                                                             :name "insert-new"}
                                                                                                            {:kind :sym
                                                                                                             :name "s"}
                                                                                                            {:kind :table
                                                                                                             :keys ["node"
                                                                                                                    "ids"]
                                                                                                             :children [; "node"
                                                                                                                        {:kind :table
                                                                                                                         :keys ["kind"
                                                                                                                                "keys"]
                                                                                                                         :children [; "kind"
                                                                                                                                    {:kind :str
                                                                                                                                     :value "table"}
                                                                                                                                    ; "keys"
                                                                                                                                    {:kind :sym
                                                                                                                                     :name "keys"}]}
                                                                                                                        ; "ids"
                                                                                                                        {:kind :sym
                                                                                                                         :name "ids"}]}]}]}]}]}
                                                            {:kind :table
                                                             :keys ["name"
                                                                    "summary"
                                                                    "about"
                                                                    "args"
                                                                    "run"]
                                                             :children [; "name"
                                                                        {:kind :str
                                                                         :value "insert-dot"}
                                                                        ; "summary"
                                                                        {:kind :str
                                                                         :value "Insert a table read and print its entity ID: (. table key...)"}
                                                                        ; "about"
                                                                        {:kind :str
                                                                         :value "It reads table[key], then that value's next key, and so on. Lists are 1-based."}
                                                                        ; "args"
                                                                        {:kind :list
                                                                         :children [{:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "arg"}
                                                                                                {:kind :str
                                                                                                 :value "table"}
                                                                                                {:kind :str
                                                                                                 :value "id"}
                                                                                                {:kind :str
                                                                                                 :value "The table's entity ID"}]}
                                                                                    {:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "many"}
                                                                                                {:kind :str
                                                                                                 :value "keys"}
                                                                                                {:kind :str
                                                                                                 :value "id"}
                                                                                                {:kind :int
                                                                                                 :value 1}
                                                                                                {:kind :str
                                                                                                 :value "The keys' entity IDs, each read from the value before it"}]}]}
                                                                        ; "run"
                                                                        {:kind :fn
                                                                         :params ["s"
                                                                                  "a"]
                                                                         :children [{:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "insert-new"}
                                                                                                {:kind :sym
                                                                                                 :name "s"}
                                                                                                {:kind :table
                                                                                                 :keys ["node"
                                                                                                        "ids"]
                                                                                                 :children [; "node"
                                                                                                            {:kind :table
                                                                                                             :keys ["kind"]
                                                                                                             :children [; "kind"
                                                                                                                        {:kind :str
                                                                                                                         :value "."}]}
                                                                                                            ; "ids"
                                                                                                            {:kind :call
                                                                                                             :children [{:kind :sym
                                                                                                                         :name "append"}
                                                                                                                        {:kind :list
                                                                                                                         :children [{:kind :sym
                                                                                                                                     :name "a.table"}]}
                                                                                                                        {:kind :sym
                                                                                                                         :name "a.keys"}]}]}]}]}]}
                                                            {:kind :table
                                                             :keys ["name"
                                                                    "summary"
                                                                    "args"
                                                                    "run"]
                                                             :children [; "name"
                                                                        {:kind :str
                                                                         :value "insert-length"}
                                                                        ; "summary"
                                                                        {:kind :str
                                                                         :value "Insert a length and print its entity ID: (length list)"}
                                                                        ; "args"
                                                                        {:kind :list
                                                                         :children [{:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "arg"}
                                                                                                {:kind :str
                                                                                                 :value "list"}
                                                                                                {:kind :str
                                                                                                 :value "id"}
                                                                                                {:kind :str
                                                                                                 :value "The entity ID of the list or string"}]}]}
                                                                        ; "run"
                                                                        {:kind :fn
                                                                         :params ["s"
                                                                                  "a"]
                                                                         :children [{:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "insert-new"}
                                                                                                {:kind :sym
                                                                                                 :name "s"}
                                                                                                {:kind :table
                                                                                                 :keys ["node"
                                                                                                        "ids"]
                                                                                                 :children [; "node"
                                                                                                            {:kind :table
                                                                                                             :keys ["kind"]
                                                                                                             :children [; "kind"
                                                                                                                        {:kind :str
                                                                                                                         :value "length"}]}
                                                                                                            ; "ids"
                                                                                                            {:kind :list
                                                                                                             :children [{:kind :sym
                                                                                                                         :name "a.list"}]}]}]}]}]}
                                                            {:kind :table
                                                             :keys ["name"
                                                                    "summary"
                                                                    "about"
                                                                    "args"
                                                                    "run"]
                                                             :children [; "name"
                                                                        {:kind :str
                                                                         :value "insert-op"}
                                                                        ; "summary"
                                                                        {:kind :str
                                                                         :value "Insert an operator and print its entity ID: (op operands...)"}
                                                                        ; "about"
                                                                        {:kind :str
                                                                         :value "The operators keep Fennel's meaning: / divides as floats and // floors, = and not= compare, and .. joins strings. band, bor, bxor, bnot, lshift, and rshift are the bitwise and, or, xor, not, and shifts. Each takes two or more operands, except - (one or more), %, lshift, and rshift (exactly two), and not and bnot (exactly one). length builds the length kind, which takes exactly one."}
                                                                        ; "args"
                                                                        {:kind :list
                                                                         :children [{:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "arg"}
                                                                                                {:kind :str
                                                                                                 :value "op"}
                                                                                                {:kind :str
                                                                                                 :value "op"}
                                                                                                {:kind :str
                                                                                                 :value "One of + - * / // % .. = not= < > <= >= and or not band bor bxor bnot lshift rshift length"}]}
                                                                                    {:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "many"}
                                                                                                {:kind :str
                                                                                                 :value "operands"}
                                                                                                {:kind :str
                                                                                                 :value "id"}
                                                                                                {:kind :int
                                                                                                 :value 0}
                                                                                                {:kind :str
                                                                                                 :value "The operands' entity IDs, in order"}]}]}
                                                                        ; "run"
                                                                        {:kind :fn
                                                                         :params ["s"
                                                                                  "a"]
                                                                         :children [{:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "insert-new"}
                                                                                                {:kind :sym
                                                                                                 :name "s"}
                                                                                                {:kind :if
                                                                                                 :children [{:kind "="
                                                                                                             :children [{:kind :sym
                                                                                                                         :name "a.op"}
                                                                                                                        {:kind :str
                                                                                                                         :value "length"}]}
                                                                                                            {:kind :table
                                                                                                             :keys ["node"
                                                                                                                    "ids"]
                                                                                                             :children [; "node"
                                                                                                                        {:kind :table
                                                                                                                         :keys ["kind"]
                                                                                                                         :children [; "kind"
                                                                                                                                    {:kind :str
                                                                                                                                     :value "length"}]}
                                                                                                                        ; "ids"
                                                                                                                        {:kind :sym
                                                                                                                         :name "a.operands"}]}
                                                                                                            {:kind "."
                                                                                                             :children [{:kind :sym
                                                                                                                         :name "operators"}
                                                                                                                        {:kind :sym
                                                                                                                         :name "a.op"}]}
                                                                                                            {:kind :table
                                                                                                             :keys ["node"
                                                                                                                    "ids"]
                                                                                                             :children [; "node"
                                                                                                                        {:kind :table
                                                                                                                         :keys ["kind"]
                                                                                                                         :children [; "kind"
                                                                                                                                    {:kind :sym
                                                                                                                                     :name "a.op"}]}
                                                                                                                        ; "ids"
                                                                                                                        {:kind :sym
                                                                                                                         :name "a.operands"}]}
                                                                                                            ; else
                                                                                                            {:kind :table
                                                                                                             :keys ["error"]
                                                                                                             :children [; "error"
                                                                                                                        {:kind ".."
                                                                                                                         :children [{:kind :str
                                                                                                                                     :value "invalid operator: "}
                                                                                                                                    {:kind :sym
                                                                                                                                     :name "a.op"}
                                                                                                                                    {:kind :str
                                                                                                                                     :value " (expected +, -, *, /, //, %, .., =, not=, <, >, <=, >=, and, or, not, band, bor, bxor, bnot, lshift, or rshift (and length, the length kind))"}]}]}]}]}]}]}
                                                            {:kind :table
                                                             :keys ["name"
                                                                    "summary"
                                                                    "args"
                                                                    "run"]
                                                             :children [; "name"
                                                                        {:kind :str
                                                                         :value "insert-call"}
                                                                        ; "summary"
                                                                        {:kind :str
                                                                         :value "Insert a call and print its entity ID: (callee args...)"}
                                                                        ; "args"
                                                                        {:kind :list
                                                                         :children [{:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "arg"}
                                                                                                {:kind :str
                                                                                                 :value "callee"}
                                                                                                {:kind :str
                                                                                                 :value "id"}
                                                                                                {:kind :str
                                                                                                 :value "The function's entity ID, any expression"}]}
                                                                                    {:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "many"}
                                                                                                {:kind :str
                                                                                                 :value "args"}
                                                                                                {:kind :str
                                                                                                 :value "id"}
                                                                                                {:kind :int
                                                                                                 :value 0}
                                                                                                {:kind :str
                                                                                                 :value "The arguments' entity IDs, in order"}]}]}
                                                                        ; "run"
                                                                        {:kind :fn
                                                                         :params ["s"
                                                                                  "a"]
                                                                         :children [{:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "insert-new"}
                                                                                                {:kind :sym
                                                                                                 :name "s"}
                                                                                                {:kind :table
                                                                                                 :keys ["node"
                                                                                                        "ids"]
                                                                                                 :children [; "node"
                                                                                                            {:kind :table
                                                                                                             :keys ["kind"]
                                                                                                             :children [; "kind"
                                                                                                                        {:kind :str
                                                                                                                         :value "call"}]}
                                                                                                            ; "ids"
                                                                                                            {:kind :call
                                                                                                             :children [{:kind :sym
                                                                                                                         :name "append"}
                                                                                                                        {:kind :list
                                                                                                                         :children [{:kind :sym
                                                                                                                                     :name "a.callee"}]}
                                                                                                                        {:kind :sym
                                                                                                                         :name "a.args"}]}]}]}]}]}
                                                            {:kind :table
                                                             :keys ["name"
                                                                    "summary"
                                                                    "about"
                                                                    "args"
                                                                    "run"]
                                                             :children [; "name"
                                                                        {:kind :str
                                                                         :value "insert-if"}
                                                                        ; "summary"
                                                                        {:kind :str
                                                                         :value "Insert an if and print its entity ID: (if c1 t1 [c2 t2]... [else])"}
                                                                        ; "about"
                                                                        {:kind :str
                                                                         :value "Conditions and branches come in pairs, and a last, unpaired child is the else: `insert-if C T E` is (if C T E). Without an else, the value is nil when no condition holds."}
                                                                        ; "args"
                                                                        {:kind :list
                                                                         :children [{:kind :table
                                                                                     :keys ["key"
                                                                                            "label"
                                                                                            "kind"
                                                                                            "many"
                                                                                            "least"
                                                                                            "help"]
                                                                                     :children [; "key"
                                                                                                {:kind :str
                                                                                                 :value "children"}
                                                                                                ; "label"
                                                                                                {:kind :str
                                                                                                 :value "ID"}
                                                                                                ; "kind"
                                                                                                {:kind :str
                                                                                                 :value "id"}
                                                                                                ; "many"
                                                                                                {:kind :bool
                                                                                                 :value true}
                                                                                                ; "least"
                                                                                                {:kind :int
                                                                                                 :value 2}
                                                                                                ; "help"
                                                                                                {:kind :str
                                                                                                 :value "Condition and branch entity IDs, then an optional else"}]}]}
                                                                        ; "run"
                                                                        {:kind :call
                                                                         :children [{:kind :sym
                                                                                     :name "parent-of"}
                                                                                    {:kind :str
                                                                                     :value "if"}
                                                                                    {:kind :str
                                                                                     :value "children"}]}]}
                                                            {:kind :table
                                                             :keys ["name"
                                                                    "summary"
                                                                    "args"
                                                                    "run"]
                                                             :children [; "name"
                                                                        {:kind :str
                                                                         :value "insert-do"}
                                                                        ; "summary"
                                                                        {:kind :str
                                                                         :value "Insert a do and print its entity ID: (do body...)"}
                                                                        ; "args"
                                                                        {:kind :list
                                                                         :children [{:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "many"}
                                                                                                {:kind :str
                                                                                                 :value "body"}
                                                                                                {:kind :str
                                                                                                 :value "id"}
                                                                                                {:kind :int
                                                                                                 :value 1}
                                                                                                {:kind :str
                                                                                                 :value "The body expressions' entity IDs, in order"}]}]}
                                                                        ; "run"
                                                                        {:kind :call
                                                                         :children [{:kind :sym
                                                                                     :name "parent-of"}
                                                                                    {:kind :str
                                                                                     :value "do"}
                                                                                    {:kind :str
                                                                                     :value "body"}]}]}
                                                            {:kind :table
                                                             :keys ["name"
                                                                    "summary"
                                                                    "about"
                                                                    "args"
                                                                    "options"
                                                                    "run"]
                                                             :children [; "name"
                                                                        {:kind :str
                                                                         :value "insert-fn"}
                                                                        ; "summary"
                                                                        {:kind :str
                                                                         :value "Insert a function and print its entity ID: (fn name [params...] body...)"}
                                                                        ; "about"
                                                                        {:kind :str
                                                                         :value "With --name the function can call itself by that name, and Fennel also binds the name in the scope where the function is defined, for the forms after it. Parameter names must differ."}
                                                                        ; "args"
                                                                        {:kind :list
                                                                         :children [{:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "many"}
                                                                                                {:kind :str
                                                                                                 :value "params"}
                                                                                                {:kind :str
                                                                                                 :value "name"}
                                                                                                {:kind :int
                                                                                                 :value 0}
                                                                                                {:kind :str
                                                                                                 :value "The parameter names, in order"}]}]}
                                                                        ; "options"
                                                                        {:kind :list
                                                                         :children [{:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "option"}
                                                                                                {:kind :str
                                                                                                 :value "--name"}
                                                                                                {:kind :str
                                                                                                 :value "name"}
                                                                                                {:kind :str
                                                                                                 :value "The function's own name"}]}
                                                                                    {:kind :sym
                                                                                     :name "body-option"}]}
                                                                        ; "run"
                                                                        {:kind :fn
                                                                         :params ["s"
                                                                                  "a"]
                                                                         :children [{:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "insert-new"}
                                                                                                {:kind :sym
                                                                                                 :name "s"}
                                                                                                {:kind :table
                                                                                                 :keys ["node"
                                                                                                        "ids"]
                                                                                                 :children [; "node"
                                                                                                            {:kind :table
                                                                                                             :keys ["kind"
                                                                                                                    "name"
                                                                                                                    "params"]
                                                                                                             :children [; "kind"
                                                                                                                        {:kind :str
                                                                                                                         :value "fn"}
                                                                                                                        ; "name"
                                                                                                                        {:kind :sym
                                                                                                                         :name "a.name"}
                                                                                                                        ; "params"
                                                                                                                        {:kind :sym
                                                                                                                         :name "a.params"}]}
                                                                                                            ; "ids"
                                                                                                            {:kind :sym
                                                                                                             :name "a.body"}]}]}]}]}
                                                            {:kind :table
                                                             :keys ["name"
                                                                    "summary"
                                                                    "about"
                                                                    "args"
                                                                    "options"
                                                                    "run"]
                                                             :children [; "name"
                                                                        {:kind :str
                                                                         :value "insert-let"}
                                                                        ; "summary"
                                                                        {:kind :str
                                                                         :value "Insert a let and print its entity ID: (let [name value ...] body...)"}
                                                                        ; "about"
                                                                        {:kind :str
                                                                         :value "Bindings are made in order, so each value sees the names before it, and the body sees them all. Names must differ."}
                                                                        ; "args"
                                                                        {:kind :list
                                                                         :children [{:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "many"}
                                                                                                {:kind :str
                                                                                                 :value "bindings"}
                                                                                                {:kind :str
                                                                                                 :value "binding"}
                                                                                                {:kind :int
                                                                                                 :value 1}
                                                                                                {:kind :str
                                                                                                 :value "Bindings as NAME=ID, such as `x=7`, in order"}]}]}
                                                                        ; "options"
                                                                        {:kind :list
                                                                         :children [{:kind :sym
                                                                                     :name "body-option"}]}
                                                                        ; "run"
                                                                        {:kind :fn
                                                                         :params ["s"
                                                                                  "a"]
                                                                         :children [{:kind :let
                                                                                     :names ["names"
                                                                                             "ids"]
                                                                                     :children [; names
                                                                                                {:kind :list
                                                                                                 :children []}
                                                                                                ; ids
                                                                                                {:kind :list
                                                                                                 :children []}
                                                                                                ; in
                                                                                                {:kind :each
                                                                                                 :names ["_"
                                                                                                         "b"]
                                                                                                 :children [{:kind :call
                                                                                                             :children [{:kind :sym
                                                                                                                         :name "ipairs"}
                                                                                                                        {:kind :sym
                                                                                                                         :name "a.bindings"}]}
                                                                                                            {:kind :call
                                                                                                             :children [{:kind :sym
                                                                                                                         :name "table.insert"}
                                                                                                                        {:kind :sym
                                                                                                                         :name "names"}
                                                                                                                        {:kind :sym
                                                                                                                         :name "b.name"}]}
                                                                                                            {:kind :call
                                                                                                             :children [{:kind :sym
                                                                                                                         :name "table.insert"}
                                                                                                                        {:kind :sym
                                                                                                                         :name "ids"}
                                                                                                                        {:kind :sym
                                                                                                                         :name "b.id"}]}]}
                                                                                                {:kind :call
                                                                                                 :children [{:kind :sym
                                                                                                             :name "insert-new"}
                                                                                                            {:kind :sym
                                                                                                             :name "s"}
                                                                                                            {:kind :table
                                                                                                             :keys ["node"
                                                                                                                    "ids"]
                                                                                                             :children [; "node"
                                                                                                                        {:kind :table
                                                                                                                         :keys ["kind"
                                                                                                                                "names"]
                                                                                                                         :children [; "kind"
                                                                                                                                    {:kind :str
                                                                                                                                     :value "let"}
                                                                                                                                    ; "names"
                                                                                                                                    {:kind :sym
                                                                                                                                     :name "names"}]}
                                                                                                                        ; "ids"
                                                                                                                        {:kind :call
                                                                                                                         :children [{:kind :sym
                                                                                                                                     :name "append"}
                                                                                                                                    {:kind :sym
                                                                                                                                     :name "ids"}
                                                                                                                                    {:kind :sym
                                                                                                                                     :name "a.body"}]}]}]}]}]}]}
                                                            {:kind :table
                                                             :keys ["name"
                                                                    "summary"
                                                                    "args"
                                                                    "run"]
                                                             :children [; "name"
                                                                        {:kind :str
                                                                         :value "insert-local"}
                                                                        ; "summary"
                                                                        {:kind :str
                                                                         :value "Insert a local and print its entity ID: (local name value)"}
                                                                        ; "args"
                                                                        {:kind :list
                                                                         :children [{:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "arg"}
                                                                                                {:kind :str
                                                                                                 :value "name"}
                                                                                                {:kind :str
                                                                                                 :value "name"}
                                                                                                {:kind :str
                                                                                                 :value "The name it binds, for the forms after it"}]}
                                                                                    {:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "arg"}
                                                                                                {:kind :str
                                                                                                 :value "value"}
                                                                                                {:kind :str
                                                                                                 :value "id"}
                                                                                                {:kind :str
                                                                                                 :value "The value's entity ID"}]}]}
                                                                        ; "run"
                                                                        {:kind :fn
                                                                         :params ["s"
                                                                                  "a"]
                                                                         :children [{:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "insert-new"}
                                                                                                {:kind :sym
                                                                                                 :name "s"}
                                                                                                {:kind :table
                                                                                                 :keys ["node"
                                                                                                        "ids"]
                                                                                                 :children [; "node"
                                                                                                            {:kind :table
                                                                                                             :keys ["kind"
                                                                                                                    "name"]
                                                                                                             :children [; "kind"
                                                                                                                        {:kind :str
                                                                                                                         :value "local"}
                                                                                                                        ; "name"
                                                                                                                        {:kind :sym
                                                                                                                         :name "a.name"}]}
                                                                                                            ; "ids"
                                                                                                            {:kind :list
                                                                                                             :children [{:kind :sym
                                                                                                                         :name "a.value"}]}]}]}]}]}
                                                            {:kind :table
                                                             :keys ["name"
                                                                    "summary"
                                                                    "about"
                                                                    "args"
                                                                    "run"]
                                                             :children [; "name"
                                                                        {:kind :str
                                                                         :value "insert-var"}
                                                                        ; "summary"
                                                                        {:kind :str
                                                                         :value "Insert a var and print its entity ID: (var name value)"}
                                                                        ; "about"
                                                                        {:kind :str
                                                                         :value "A var is a local that `set` can change."}
                                                                        ; "args"
                                                                        {:kind :list
                                                                         :children [{:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "arg"}
                                                                                                {:kind :str
                                                                                                 :value "name"}
                                                                                                {:kind :str
                                                                                                 :value "name"}
                                                                                                {:kind :str
                                                                                                 :value "The name it binds, for the forms after it"}]}
                                                                                    {:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "arg"}
                                                                                                {:kind :str
                                                                                                 :value "value"}
                                                                                                {:kind :str
                                                                                                 :value "id"}
                                                                                                {:kind :str
                                                                                                 :value "The initial value's entity ID"}]}]}
                                                                        ; "run"
                                                                        {:kind :fn
                                                                         :params ["s"
                                                                                  "a"]
                                                                         :children [{:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "insert-new"}
                                                                                                {:kind :sym
                                                                                                 :name "s"}
                                                                                                {:kind :table
                                                                                                 :keys ["node"
                                                                                                        "ids"]
                                                                                                 :children [; "node"
                                                                                                            {:kind :table
                                                                                                             :keys ["kind"
                                                                                                                    "name"]
                                                                                                             :children [; "kind"
                                                                                                                        {:kind :str
                                                                                                                         :value "var"}
                                                                                                                        ; "name"
                                                                                                                        {:kind :sym
                                                                                                                         :name "a.name"}]}
                                                                                                            ; "ids"
                                                                                                            {:kind :list
                                                                                                             :children [{:kind :sym
                                                                                                                         :name "a.value"}]}]}]}]}]}
                                                            {:kind :table
                                                             :keys ["name"
                                                                    "summary"
                                                                    "args"
                                                                    "run"]
                                                             :children [; "name"
                                                                        {:kind :str
                                                                         :value "insert-set"}
                                                                        ; "summary"
                                                                        {:kind :str
                                                                         :value "Insert a set and print its entity ID: (set target value)"}
                                                                        ; "args"
                                                                        {:kind :list
                                                                         :children [{:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "arg"}
                                                                                                {:kind :str
                                                                                                 :value "target"}
                                                                                                {:kind :str
                                                                                                 :value "id"}
                                                                                                {:kind :str
                                                                                                 :value "A sym (a var, or a field as in t.x) or a `.` node to assign to"}]}
                                                                                    {:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "arg"}
                                                                                                {:kind :str
                                                                                                 :value "value"}
                                                                                                {:kind :str
                                                                                                 :value "id"}
                                                                                                {:kind :str
                                                                                                 :value "The new value's entity ID"}]}]}
                                                                        ; "run"
                                                                        {:kind :fn
                                                                         :params ["s"
                                                                                  "a"]
                                                                         :children [{:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "insert-new"}
                                                                                                {:kind :sym
                                                                                                 :name "s"}
                                                                                                {:kind :table
                                                                                                 :keys ["node"
                                                                                                        "ids"]
                                                                                                 :children [; "node"
                                                                                                            {:kind :table
                                                                                                             :keys ["kind"]
                                                                                                             :children [; "kind"
                                                                                                                        {:kind :str
                                                                                                                         :value "set"}]}
                                                                                                            ; "ids"
                                                                                                            {:kind :list
                                                                                                             :children [{:kind :sym
                                                                                                                         :name "a.target"}
                                                                                                                        {:kind :sym
                                                                                                                         :name "a.value"}]}]}]}]}]}
                                                            {:kind :table
                                                             :keys ["name"
                                                                    "summary"
                                                                    "about"
                                                                    "args"
                                                                    "options"
                                                                    "run"]
                                                             :children [; "name"
                                                                        {:kind :str
                                                                         :value "insert-each"}
                                                                        ; "summary"
                                                                        {:kind :str
                                                                         :value "Insert an each loop and print its entity ID: (each [names... iterator] body...)"}
                                                                        ; "about"
                                                                        {:kind :str
                                                                         :value "Each step binds the names to the iterator's values, as in (each [i v (ipairs xs)] ...)."}
                                                                        ; "args"
                                                                        {:kind :list
                                                                         :children [{:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "many"}
                                                                                                {:kind :str
                                                                                                 :value "names"}
                                                                                                {:kind :str
                                                                                                 :value "name"}
                                                                                                {:kind :int
                                                                                                 :value 1}
                                                                                                {:kind :str
                                                                                                 :value "The names each step binds, such as `i v`"}]}]}
                                                                        ; "options"
                                                                        {:kind :list
                                                                         :children [{:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "required"}
                                                                                                {:kind :str
                                                                                                 :value "--iterator"}
                                                                                                {:kind :str
                                                                                                 :value "id"}
                                                                                                {:kind :str
                                                                                                 :value "The iterator expression's entity ID, such as a call to ipairs"}]}
                                                                                    {:kind :sym
                                                                                     :name "body-option"}]}
                                                                        ; "run"
                                                                        {:kind :fn
                                                                         :params ["s"
                                                                                  "a"]
                                                                         :children [{:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "insert-new"}
                                                                                                {:kind :sym
                                                                                                 :name "s"}
                                                                                                {:kind :table
                                                                                                 :keys ["node"
                                                                                                        "ids"]
                                                                                                 :children [; "node"
                                                                                                            {:kind :table
                                                                                                             :keys ["kind"
                                                                                                                    "names"]
                                                                                                             :children [; "kind"
                                                                                                                        {:kind :str
                                                                                                                         :value "each"}
                                                                                                                        ; "names"
                                                                                                                        {:kind :sym
                                                                                                                         :name "a.names"}]}
                                                                                                            ; "ids"
                                                                                                            {:kind :call
                                                                                                             :children [{:kind :sym
                                                                                                                         :name "append"}
                                                                                                                        {:kind :list
                                                                                                                         :children [{:kind :sym
                                                                                                                                     :name "a.iterator"}]}
                                                                                                                        {:kind :sym
                                                                                                                         :name "a.body"}]}]}]}]}]}
                                                            {:kind :table
                                                             :keys ["name"
                                                                    "summary"
                                                                    "about"
                                                                    "args"
                                                                    "options"
                                                                    "run"]
                                                             :children [; "name"
                                                                        {:kind :str
                                                                         :value "insert-for"}
                                                                        ; "summary"
                                                                        {:kind :str
                                                                         :value "Insert a numeric for loop and print its entity ID: (for [name start stop step] body...)"}
                                                                        ; "about"
                                                                        {:kind :str
                                                                         :value "The step is always given; a loop that counts by one has a step of 1."}
                                                                        ; "args"
                                                                        {:kind :list
                                                                         :children [{:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "arg"}
                                                                                                {:kind :str
                                                                                                 :value "name"}
                                                                                                {:kind :str
                                                                                                 :value "name"}
                                                                                                {:kind :str
                                                                                                 :value "The name each step binds"}]}
                                                                                    {:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "arg"}
                                                                                                {:kind :str
                                                                                                 :value "start"}
                                                                                                {:kind :str
                                                                                                 :value "id"}
                                                                                                {:kind :str
                                                                                                 :value "The start's entity ID"}]}
                                                                                    {:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "arg"}
                                                                                                {:kind :str
                                                                                                 :value "stop"}
                                                                                                {:kind :str
                                                                                                 :value "id"}
                                                                                                {:kind :str
                                                                                                 :value "The stop's entity ID, the last value included"}]}
                                                                                    {:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "arg"}
                                                                                                {:kind :str
                                                                                                 :value "step"}
                                                                                                {:kind :str
                                                                                                 :value "id"}
                                                                                                {:kind :str
                                                                                                 :value "The step's entity ID"}]}]}
                                                                        ; "options"
                                                                        {:kind :list
                                                                         :children [{:kind :sym
                                                                                     :name "body-option"}]}
                                                                        ; "run"
                                                                        {:kind :fn
                                                                         :params ["s"
                                                                                  "a"]
                                                                         :children [{:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "insert-new"}
                                                                                                {:kind :sym
                                                                                                 :name "s"}
                                                                                                {:kind :table
                                                                                                 :keys ["node"
                                                                                                        "ids"]
                                                                                                 :children [; "node"
                                                                                                            {:kind :table
                                                                                                             :keys ["kind"
                                                                                                                    "name"]
                                                                                                             :children [; "kind"
                                                                                                                        {:kind :str
                                                                                                                         :value "for"}
                                                                                                                        ; "name"
                                                                                                                        {:kind :sym
                                                                                                                         :name "a.name"}]}
                                                                                                            ; "ids"
                                                                                                            {:kind :call
                                                                                                             :children [{:kind :sym
                                                                                                                         :name "append"}
                                                                                                                        {:kind :list
                                                                                                                         :children [{:kind :sym
                                                                                                                                     :name "a.start"}
                                                                                                                                    {:kind :sym
                                                                                                                                     :name "a.stop"}
                                                                                                                                    {:kind :sym
                                                                                                                                     :name "a.step"}]}
                                                                                                                        {:kind :sym
                                                                                                                         :name "a.body"}]}]}]}]}]}
                                                            {:kind :table
                                                             :keys ["name"
                                                                    "summary"
                                                                    "about"
                                                                    "args"
                                                                    "run"]
                                                             :children [; "name"
                                                                        {:kind :str
                                                                         :value "insert-while"}
                                                                        ; "summary"
                                                                        {:kind :str
                                                                         :value "Insert a while loop and print its entity ID: (while condition body...)"}
                                                                        ; "about"
                                                                        {:kind :str
                                                                         :value "The body runs again each time the condition holds, and the loop's value is nil."}
                                                                        ; "args"
                                                                        {:kind :list
                                                                         :children [{:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "arg"}
                                                                                                {:kind :str
                                                                                                 :value "condition"}
                                                                                                {:kind :str
                                                                                                 :value "id"}
                                                                                                {:kind :str
                                                                                                 :value "The condition's entity ID"}]}
                                                                                    {:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "many"}
                                                                                                {:kind :str
                                                                                                 :value "body"}
                                                                                                {:kind :str
                                                                                                 :value "id"}
                                                                                                {:kind :int
                                                                                                 :value 1}
                                                                                                {:kind :str
                                                                                                 :value "The body expressions' entity IDs, in order"}]}]}
                                                                        ; "run"
                                                                        {:kind :fn
                                                                         :params ["s"
                                                                                  "a"]
                                                                         :children [{:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "insert-new"}
                                                                                                {:kind :sym
                                                                                                 :name "s"}
                                                                                                {:kind :table
                                                                                                 :keys ["node"
                                                                                                        "ids"]
                                                                                                 :children [; "node"
                                                                                                            {:kind :table
                                                                                                             :keys ["kind"]
                                                                                                             :children [; "kind"
                                                                                                                        {:kind :str
                                                                                                                         :value "while"}]}
                                                                                                            ; "ids"
                                                                                                            {:kind :call
                                                                                                             :children [{:kind :sym
                                                                                                                         :name "append"}
                                                                                                                        {:kind :list
                                                                                                                         :children [{:kind :sym
                                                                                                                                     :name "a.condition"}]}
                                                                                                                        {:kind :sym
                                                                                                                         :name "a.body"}]}]}]}]}]}]}]}
                                    {:kind :table
                                     :keys ["title" "commands"]
                                     :children [; "title"
                                                {:kind :str
                                                 :value "Edit trees in place"}
                                                ; "commands"
                                                {:kind :list
                                                 :children [{:kind :table
                                                             :keys ["name"
                                                                    "summary"
                                                                    "about"
                                                                    "args"
                                                                    "run"]
                                                             :children [; "name"
                                                                        {:kind :str
                                                                         :value "set-child"}
                                                                        ; "summary"
                                                                        {:kind :str
                                                                         :value "Make CHILD the child of PARENT at POSITION, in place of the child there"}
                                                                        ; "about"
                                                                        {:kind :str
                                                                         :value "Any position the kind has can change, a call's callee and a let's body included. The child there before is unchanged and no longer under PARENT. CHILD can't be one that holds PARENT."}
                                                                        ; "args"
                                                                        {:kind :list
                                                                         :children [{:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "arg"}
                                                                                                {:kind :str
                                                                                                 :value "parent"}
                                                                                                {:kind :str
                                                                                                 :value "id"}
                                                                                                {:kind :str
                                                                                                 :value "The parent's entity ID"}]}
                                                                                    {:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "arg"}
                                                                                                {:kind :str
                                                                                                 :value "position"}
                                                                                                {:kind :str
                                                                                                 :value "position"}
                                                                                                {:kind :str
                                                                                                 :value "The 1-based position among its children"}]}
                                                                                    {:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "arg"}
                                                                                                {:kind :str
                                                                                                 :value "child"}
                                                                                                {:kind :str
                                                                                                 :value "id"}
                                                                                                {:kind :str
                                                                                                 :value "The new child's entity ID"}]}]}
                                                                        ; "run"
                                                                        {:kind :fn
                                                                         :params ["s"
                                                                                  "a"]
                                                                         :children [{:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "edit-one"}
                                                                                                {:kind :sym
                                                                                                 :name "s"}
                                                                                                {:kind :sym
                                                                                                 :name "a.parent"}
                                                                                                {:kind :table
                                                                                                 :keys ["command"
                                                                                                        "position"]
                                                                                                 :children [; "command"
                                                                                                            {:kind :str
                                                                                                             :value "set-child"}
                                                                                                            ; "position"
                                                                                                            {:kind :sym
                                                                                                             :name "a.position"}]}
                                                                                                {:kind :sym
                                                                                                 :name "a.child"}]}]}]}
                                                            {:kind :table
                                                             :keys ["name"
                                                                    "summary"
                                                                    "about"
                                                                    "args"
                                                                    "run"]
                                                             :children [; "name"
                                                                        {:kind :str
                                                                         :value "replace"}
                                                                        ; "summary"
                                                                        {:kind :str
                                                                         :value "Put NEW everywhere OLD is a child"}
                                                                        ; "about"
                                                                        {:kind :str
                                                                         :value "OLD itself is unchanged, and no longer in those trees. A root, with no parent, is refused."}
                                                                        ; "args"
                                                                        {:kind :list
                                                                         :children [{:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "arg"}
                                                                                                {:kind :str
                                                                                                 :value "old"}
                                                                                                {:kind :str
                                                                                                 :value "id"}
                                                                                                {:kind :str
                                                                                                 :value "The entity ID to take out"}]}
                                                                                    {:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "arg"}
                                                                                                {:kind :str
                                                                                                 :value "new"}
                                                                                                {:kind :str
                                                                                                 :value "id"}
                                                                                                {:kind :str
                                                                                                 :value "The entity ID to put in its place"}]}]}
                                                                        ; "run"
                                                                        {:kind :fn
                                                                         :params ["s"
                                                                                  "a"]
                                                                         :children [{:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "replace-all"}
                                                                                                {:kind :sym
                                                                                                 :name "s"}
                                                                                                {:kind :sym
                                                                                                 :name "a.old"}
                                                                                                {:kind :sym
                                                                                                 :name "a.new"}]}]}]}
                                                            {:kind :table
                                                             :keys ["name"
                                                                    "summary"
                                                                    "about"
                                                                    "args"
                                                                    "options"
                                                                    "run"]
                                                             :children [; "name"
                                                                        {:kind :str
                                                                         :value "insert-child"}
                                                                        ; "summary"
                                                                        {:kind :str
                                                                         :value "Insert CHILD at POSITION where a kind's child count varies"}
                                                                        ; "about"
                                                                        {:kind :str
                                                                         :value "Later children move one position on. Positions run from a stretch's first to just past its last: a list's elements, a call's arguments from position 2, an if's children, the bodies of fn, let, do, each, and for, the keys of a `.`, and an operator's operands. With --name it adds a let binding or a table entry, at 1 to the number of them + 1; a let takes a body expression without --name."}
                                                                        ; "args"
                                                                        {:kind :list
                                                                         :children [{:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "arg"}
                                                                                                {:kind :str
                                                                                                 :value "parent"}
                                                                                                {:kind :str
                                                                                                 :value "id"}
                                                                                                {:kind :str
                                                                                                 :value "The parent's entity ID"}]}
                                                                                    {:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "arg"}
                                                                                                {:kind :str
                                                                                                 :value "position"}
                                                                                                {:kind :str
                                                                                                 :value "position"}
                                                                                                {:kind :str
                                                                                                 :value "The 1-based position the child takes"}]}
                                                                                    {:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "arg"}
                                                                                                {:kind :str
                                                                                                 :value "child"}
                                                                                                {:kind :str
                                                                                                 :value "id"}
                                                                                                {:kind :str
                                                                                                 :value "The new child's entity ID"}]}]}
                                                                        ; "options"
                                                                        {:kind :list
                                                                         :children [{:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "option"}
                                                                                                {:kind :str
                                                                                                 :value "--name"}
                                                                                                {:kind :str
                                                                                                 :value "name"}
                                                                                                {:kind :str
                                                                                                 :value "The name a let binds to CHILD, or the key a table gives it"}]}]}
                                                                        ; "run"
                                                                        {:kind :fn
                                                                         :params ["s"
                                                                                  "a"]
                                                                         :children [{:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "edit-one"}
                                                                                                {:kind :sym
                                                                                                 :name "s"}
                                                                                                {:kind :sym
                                                                                                 :name "a.parent"}
                                                                                                {:kind :table
                                                                                                 :keys ["command"
                                                                                                        "position"
                                                                                                        "name"]
                                                                                                 :children [; "command"
                                                                                                            {:kind :str
                                                                                                             :value "insert-child"}
                                                                                                            ; "position"
                                                                                                            {:kind :sym
                                                                                                             :name "a.position"}
                                                                                                            ; "name"
                                                                                                            {:kind :sym
                                                                                                             :name "a.name"}]}
                                                                                                {:kind :sym
                                                                                                 :name "a.child"}]}]}]}
                                                            {:kind :table
                                                             :keys ["name"
                                                                    "summary"
                                                                    "about"
                                                                    "args"
                                                                    "run"]
                                                             :children [; "name"
                                                                        {:kind :str
                                                                         :value "remove-child"}
                                                                        ; "summary"
                                                                        {:kind :str
                                                                         :value "Remove the child at POSITION where a kind's child count varies"}
                                                                        ; "about"
                                                                        {:kind :str
                                                                         :value "Later children move one position back. It removes a let binding or a table entry with its name. The child itself stays in the store."}
                                                                        ; "args"
                                                                        {:kind :list
                                                                         :children [{:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "arg"}
                                                                                                {:kind :str
                                                                                                 :value "parent"}
                                                                                                {:kind :str
                                                                                                 :value "id"}
                                                                                                {:kind :str
                                                                                                 :value "The parent's entity ID"}]}
                                                                                    {:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "arg"}
                                                                                                {:kind :str
                                                                                                 :value "position"}
                                                                                                {:kind :str
                                                                                                 :value "position"}
                                                                                                {:kind :str
                                                                                                 :value "The 1-based position of the child to remove"}]}]}
                                                                        ; "run"
                                                                        {:kind :fn
                                                                         :params ["s"
                                                                                  "a"]
                                                                         :children [{:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "edit-one"}
                                                                                                {:kind :sym
                                                                                                 :name "s"}
                                                                                                {:kind :sym
                                                                                                 :name "a.parent"}
                                                                                                {:kind :table
                                                                                                 :keys ["command"
                                                                                                        "position"]
                                                                                                 :children [; "command"
                                                                                                            {:kind :str
                                                                                                             :value "remove-child"}
                                                                                                            ; "position"
                                                                                                            {:kind :sym
                                                                                                             :name "a.position"}]}]}]}]}
                                                            {:kind :table
                                                             :keys ["name"
                                                                    "summary"
                                                                    "about"
                                                                    "args"
                                                                    "run"]
                                                             :children [; "name"
                                                                        {:kind :str
                                                                         :value "swap-children"}
                                                                        ; "summary"
                                                                        {:kind :str
                                                                         :value "Exchange the children of PARENT at positions I and J"}
                                                                        ; "about"
                                                                        {:kind :str
                                                                         :value "Any positions the kind has can be swapped, as for set-child, a call's callee and a let's body included. Only the children move: a let's names and a table's keys stay at their positions. I and J can be the same, which changes nothing."}
                                                                        ; "args"
                                                                        {:kind :list
                                                                         :children [{:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "arg"}
                                                                                                {:kind :str
                                                                                                 :value "parent"}
                                                                                                {:kind :str
                                                                                                 :value "id"}
                                                                                                {:kind :str
                                                                                                 :value "The parent's entity ID"}]}
                                                                                    {:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "arg"}
                                                                                                {:kind :str
                                                                                                 :value "i"}
                                                                                                {:kind :str
                                                                                                 :value "position"}
                                                                                                {:kind :str
                                                                                                 :value "The 1-based position of one child"}]}
                                                                                    {:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "arg"}
                                                                                                {:kind :str
                                                                                                 :value "j"}
                                                                                                {:kind :str
                                                                                                 :value "position"}
                                                                                                {:kind :str
                                                                                                 :value "The 1-based position of the other"}]}]}
                                                                        ; "run"
                                                                        {:kind :fn
                                                                         :params ["s"
                                                                                  "a"]
                                                                         :children [{:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "edit-one"}
                                                                                                {:kind :sym
                                                                                                 :name "s"}
                                                                                                {:kind :sym
                                                                                                 :name "a.parent"}
                                                                                                {:kind :table
                                                                                                 :keys ["command"
                                                                                                        "position"
                                                                                                        "other"]
                                                                                                 :children [; "command"
                                                                                                            {:kind :str
                                                                                                             :value "swap-children"}
                                                                                                            ; "position"
                                                                                                            {:kind :sym
                                                                                                             :name "a.i"}
                                                                                                            ; "other"
                                                                                                            {:kind :sym
                                                                                                             :name "a.j"}]}]}]}]}
                                                            {:kind :table
                                                             :keys ["name"
                                                                    "summary"
                                                                    "args"
                                                                    "run"]
                                                             :children [; "name"
                                                                        {:kind :str
                                                                         :value "set-value"}
                                                                        ; "summary"
                                                                        {:kind :str
                                                                         :value "Set the value of an int, bool, or str node"}
                                                                        ; "args"
                                                                        {:kind :list
                                                                         :children [{:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "arg"}
                                                                                                {:kind :str
                                                                                                 :value "entity-id"}
                                                                                                {:kind :str
                                                                                                 :value "id"}
                                                                                                {:kind :str
                                                                                                 :value "The node's entity ID"}]}
                                                                                    {:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "arg"}
                                                                                                {:kind :str
                                                                                                 :value "value"}
                                                                                                {:kind :str
                                                                                                 :value "text"}
                                                                                                {:kind :str
                                                                                                 :value "An integer, true or false, or the string's text"}]}]}
                                                                        ; "run"
                                                                        {:kind :fn
                                                                         :params ["s"
                                                                                  "a"]
                                                                         :children [{:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "edit-one"}
                                                                                                {:kind :sym
                                                                                                 :name "s"}
                                                                                                {:kind :sym
                                                                                                 :name "a.entity-id"}
                                                                                                {:kind :table
                                                                                                 :keys ["command"
                                                                                                        "value"]
                                                                                                 :children [; "command"
                                                                                                            {:kind :str
                                                                                                             :value "set-value"}
                                                                                                            ; "value"
                                                                                                            {:kind :sym
                                                                                                             :name "a.value"}]}]}]}]}
                                                            {:kind :table
                                                             :keys ["name"
                                                                    "summary"
                                                                    "about"
                                                                    "args"
                                                                    "run"]
                                                             :children [; "name"
                                                                        {:kind :str
                                                                         :value "set-name"}
                                                                        ; "summary"
                                                                        {:kind :str
                                                                         :value "Set the name of a sym, local, var, for, or fn node"}
                                                                        ; "about"
                                                                        {:kind :str
                                                                         :value "References to the old name are unchanged."}
                                                                        ; "args"
                                                                        {:kind :list
                                                                         :children [{:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "arg"}
                                                                                                {:kind :str
                                                                                                 :value "entity-id"}
                                                                                                {:kind :str
                                                                                                 :value "id"}
                                                                                                {:kind :str
                                                                                                 :value "The node's entity ID"}]}
                                                                                    {:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "maybe"}
                                                                                                {:kind :str
                                                                                                 :value "name"}
                                                                                                {:kind :str
                                                                                                 :value "name"}
                                                                                                {:kind :str
                                                                                                 :value "The new name; without it, a fn becomes anonymous"}]}]}
                                                                        ; "run"
                                                                        {:kind :fn
                                                                         :params ["s"
                                                                                  "a"]
                                                                         :children [{:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "edit-one"}
                                                                                                {:kind :sym
                                                                                                 :name "s"}
                                                                                                {:kind :sym
                                                                                                 :name "a.entity-id"}
                                                                                                {:kind :table
                                                                                                 :keys ["command"
                                                                                                        "name"]
                                                                                                 :children [; "command"
                                                                                                            {:kind :str
                                                                                                             :value "set-name"}
                                                                                                            ; "name"
                                                                                                            {:kind :sym
                                                                                                             :name "a.name"}]}]}]}]}
                                                            {:kind :table
                                                             :keys ["name"
                                                                    "summary"
                                                                    "about"
                                                                    "args"
                                                                    "run"]
                                                             :children [; "name"
                                                                        {:kind :str
                                                                         :value "set-op"}
                                                                        ; "summary"
                                                                        {:kind :str
                                                                         :value "Set the operator of an operator node, such as + or not="}
                                                                        ; "about"
                                                                        {:kind :str
                                                                         :value "The new operator must take as many operands as the node has. length is a kind of its own, so an operator can't become it in place."}
                                                                        ; "args"
                                                                        {:kind :list
                                                                         :children [{:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "arg"}
                                                                                                {:kind :str
                                                                                                 :value "entity-id"}
                                                                                                {:kind :str
                                                                                                 :value "id"}
                                                                                                {:kind :str
                                                                                                 :value "The node's entity ID"}]}
                                                                                    {:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "arg"}
                                                                                                {:kind :str
                                                                                                 :value "op"}
                                                                                                {:kind :str
                                                                                                 :value "op"}
                                                                                                {:kind :str
                                                                                                 :value "One of + - * / // % .. = not= < > <= >= and or not band bor bxor bnot lshift rshift"}]}]}
                                                                        ; "run"
                                                                        {:kind :fn
                                                                         :params ["s"
                                                                                  "a"]
                                                                         :children [{:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "edit-one"}
                                                                                                {:kind :sym
                                                                                                 :name "s"}
                                                                                                {:kind :sym
                                                                                                 :name "a.entity-id"}
                                                                                                {:kind :table
                                                                                                 :keys ["command"
                                                                                                        "op"]
                                                                                                 :children [; "command"
                                                                                                            {:kind :str
                                                                                                             :value "set-op"}
                                                                                                            ; "op"
                                                                                                            {:kind :sym
                                                                                                             :name "a.op"}]}]}]}]}
                                                            {:kind :table
                                                             :keys ["name"
                                                                    "summary"
                                                                    "about"
                                                                    "args"
                                                                    "run"]
                                                             :children [; "name"
                                                                        {:kind :str
                                                                         :value "set-params"}
                                                                        ; "summary"
                                                                        {:kind :str
                                                                         :value "Set the parameters of a fn node"}
                                                                        ; "about"
                                                                        {:kind :str
                                                                         :value "The body is unchanged, so a symbol that named a removed parameter now refers to whatever encloses the function."}
                                                                        ; "args"
                                                                        {:kind :list
                                                                         :children [{:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "arg"}
                                                                                                {:kind :str
                                                                                                 :value "entity-id"}
                                                                                                {:kind :str
                                                                                                 :value "id"}
                                                                                                {:kind :str
                                                                                                 :value "The node's entity ID"}]}
                                                                                    {:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "many"}
                                                                                                {:kind :str
                                                                                                 :value "params"}
                                                                                                {:kind :str
                                                                                                 :value "name"}
                                                                                                {:kind :int
                                                                                                 :value 0}
                                                                                                {:kind :str
                                                                                                 :value "The new parameter names, in order; none for a function of no arguments"}]}]}
                                                                        ; "run"
                                                                        {:kind :fn
                                                                         :params ["s"
                                                                                  "a"]
                                                                         :children [{:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "edit-one"}
                                                                                                {:kind :sym
                                                                                                 :name "s"}
                                                                                                {:kind :sym
                                                                                                 :name "a.entity-id"}
                                                                                                {:kind :table
                                                                                                 :keys ["command"
                                                                                                        "params"]
                                                                                                 :children [; "command"
                                                                                                            {:kind :str
                                                                                                             :value "set-params"}
                                                                                                            ; "params"
                                                                                                            {:kind :sym
                                                                                                             :name "a.params"}]}]}]}]}
                                                            {:kind :table
                                                             :keys ["name"
                                                                    "summary"
                                                                    "about"
                                                                    "args"
                                                                    "run"]
                                                             :children [; "name"
                                                                        {:kind :str
                                                                         :value "set-names"}
                                                                        ; "summary"
                                                                        {:kind :str
                                                                         :value "Rename a let's bindings or a table's keys, one per child, or set an each's names"}
                                                                        ; "about"
                                                                        {:kind :str
                                                                         :value "A let or a table takes one name per binding or entry, in order; an each takes any number, at least one. References to the old names are unchanged."}
                                                                        ; "args"
                                                                        {:kind :list
                                                                         :children [{:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "arg"}
                                                                                                {:kind :str
                                                                                                 :value "entity-id"}
                                                                                                {:kind :str
                                                                                                 :value "id"}
                                                                                                {:kind :str
                                                                                                 :value "The node's entity ID"}]}
                                                                                    {:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "many"}
                                                                                                {:kind :str
                                                                                                 :value "names"}
                                                                                                {:kind :str
                                                                                                 :value "name"}
                                                                                                {:kind :int
                                                                                                 :value 1}
                                                                                                {:kind :str
                                                                                                 :value "The new names, in order"}]}]}
                                                                        ; "run"
                                                                        {:kind :fn
                                                                         :params ["s"
                                                                                  "a"]
                                                                         :children [{:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "edit-one"}
                                                                                                {:kind :sym
                                                                                                 :name "s"}
                                                                                                {:kind :sym
                                                                                                 :name "a.entity-id"}
                                                                                                {:kind :table
                                                                                                 :keys ["command"
                                                                                                        "names"]
                                                                                                 :children [; "command"
                                                                                                            {:kind :str
                                                                                                             :value "set-names"}
                                                                                                            ; "names"
                                                                                                            {:kind :sym
                                                                                                             :name "a.names"}]}]}]}]}]}]}]}]}
            {:kind :local
             :name "by-name"
             :children [{:kind :let
                         :names ["out"]
                         :children [; out
                                    {:kind :table :keys [] :children []}
                                    ; in
                                    {:kind :each
                                     :names ["_" "g"]
                                     :children [{:kind :call
                                                 :children [{:kind :sym
                                                             :name "ipairs"}
                                                            {:kind :sym
                                                             :name "groups"}]}
                                                {:kind :each
                                                 :names ["_" "c"]
                                                 :children [{:kind :call
                                                             :children [{:kind :sym
                                                                         :name "ipairs"}
                                                                        {:kind :sym
                                                                         :name "g.commands"}]}
                                                            {:kind :set
                                                             :children [{:kind "."
                                                                         :children [{:kind :sym
                                                                                     :name "out"}
                                                                                    {:kind :sym
                                                                                     :name "c.name"}]}
                                                                        {:kind :sym
                                                                         :name "c"}]}]}]}
                                    {:kind :sym :name "out"}]}]}
            {:kind :fn
             :name "widest"
             :params ["rows"]
             :children [{:kind :var
                         :name "width"
                         :children [{:kind :int :value 0}]}
                        {:kind :each
                         :names ["_" "row"]
                         :children [{:kind :call
                                     :children [{:kind :sym :name "ipairs"}
                                                {:kind :sym :name "rows"}]}
                                    {:kind :if
                                     :children [{:kind ">"
                                                 :children [{:kind :length
                                                             :children [{:kind "."
                                                                         :children [{:kind :sym
                                                                                     :name "row"}
                                                                                    {:kind :int
                                                                                     :value 1}]}]}
                                                            {:kind :sym
                                                             :name "width"}]}
                                                {:kind :set
                                                 :children [{:kind :sym
                                                             :name "width"}
                                                            {:kind :length
                                                             :children [{:kind "."
                                                                         :children [{:kind :sym
                                                                                     :name "row"}
                                                                                    {:kind :int
                                                                                     :value 1}]}]}]}]}]}
                        {:kind :sym :name "width"}]}
            {:kind :fn
             :name "columns"
             :params ["rows" "at-least"]
             :children [{:kind :let
                         :names ["width" "lines"]
                         :children [; width
                                    {:kind :call
                                     :children [{:kind :sym :name "math.max"}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "widest"}
                                                            {:kind :sym
                                                             :name "rows"}]}
                                                {:kind :or
                                                 :children [{:kind :sym
                                                             :name "at-least"}
                                                            {:kind :int
                                                             :value 0}]}]}
                                    ; lines
                                    {:kind :list :children []}
                                    ; in
                                    {:kind :each
                                     :names ["_" "row"]
                                     :children [{:kind :call
                                                 :children [{:kind :sym
                                                             :name "ipairs"}
                                                            {:kind :sym
                                                             :name "rows"}]}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "table.insert"}
                                                            {:kind :sym
                                                             :name "lines"}
                                                            {:kind ".."
                                                             :children [{:kind :str
                                                                         :value "  "}
                                                                        {:kind :call
                                                                         :children [{:kind :sym
                                                                                     :name "pad"}
                                                                                    {:kind "."
                                                                                     :children [{:kind :sym
                                                                                                 :name "row"}
                                                                                                {:kind :int
                                                                                                 :value 1}]}
                                                                                    {:kind :sym
                                                                                     :name "width"}]}
                                                                        {:kind :str
                                                                         :value "  "}
                                                                        {:kind "."
                                                                         :children [{:kind :sym
                                                                                     :name "row"}
                                                                                    {:kind :int
                                                                                     :value 2}]}]}]}]}
                                    {:kind :call
                                     :children [{:kind :sym
                                                 :name "table.concat"}
                                                {:kind :sym :name "lines"}
                                                {:kind :str :value "\n"}]}]}]}
            {:kind :fn
             :name "top-usage"
             :params []
             :children [{:kind :str
                         :value "al --db <FILE> <COMMAND> [ARGS]..."}]}
            {:kind :fn
             :name "top-help"
             :params []
             :children [{:kind :let
                         :names ["parts"]
                         :children [; parts
                                    {:kind :list
                                     :children [{:kind :str
                                                 :value "al reads, builds, and edits Al programs, which are trees in a SQLite store."}
                                                {:kind ".."
                                                 :children [{:kind :str
                                                             :value "Usage: "}
                                                            {:kind :call
                                                             :children [{:kind :sym
                                                                         :name "top-usage"}]}]}]}
                                    ; in
                                    {:kind :let
                                     :names ["others" "options" "sections"]
                                     :children [; others
                                                {:kind :list
                                                 :children [{:kind :list
                                                             :children [{:kind :str
                                                                         :value "help"}
                                                                        {:kind :str
                                                                         :value "Print this help, or a command's with `al help COMMAND`"}]}
                                                            {:kind :list
                                                             :children [{:kind :str
                                                                         :value "__internal skill"}
                                                                        {:kind :str
                                                                         :value "Print the guide to working with al, for agents"}]}]}
                                                ; options
                                                {:kind :list
                                                 :children [{:kind :list
                                                             :children [{:kind :str
                                                                         :value "--db <FILE>"}
                                                                        {:kind :str
                                                                         :value "The database file, created with its tables if it doesn't exist"}]}
                                                            {:kind :list
                                                             :children [{:kind :str
                                                                         :value "-h, --help"}
                                                                        {:kind :str
                                                                         :value "Print help"}]}]}
                                                ; sections
                                                {:kind :list :children []}
                                                ; in
                                                {:kind :each
                                                 :names ["_" "g"]
                                                 :children [{:kind :call
                                                             :children [{:kind :sym
                                                                         :name "ipairs"}
                                                                        {:kind :sym
                                                                         :name "groups"}]}
                                                            {:kind :let
                                                             :names ["rows"]
                                                             :children [; rows
                                                                        {:kind :list
                                                                         :children []}
                                                                        ; in
                                                                        {:kind :each
                                                                         :names ["_"
                                                                                 "c"]
                                                                         :children [{:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "ipairs"}
                                                                                                {:kind :sym
                                                                                                 :name "g.commands"}]}
                                                                                    {:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "table.insert"}
                                                                                                {:kind :sym
                                                                                                 :name "rows"}
                                                                                                {:kind :list
                                                                                                 :children [{:kind :sym
                                                                                                             :name "c.name"}
                                                                                                            {:kind :sym
                                                                                                             :name "c.summary"}]}]}]}
                                                                        {:kind :call
                                                                         :children [{:kind :sym
                                                                                     :name "table.insert"}
                                                                                    {:kind :sym
                                                                                     :name "sections"}
                                                                                    {:kind :list
                                                                                     :children [{:kind :sym
                                                                                                 :name "g.title"}
                                                                                                {:kind :sym
                                                                                                 :name "rows"}]}]}]}]}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "table.insert"}
                                                            {:kind :sym
                                                             :name "sections"}
                                                            {:kind :list
                                                             :children [{:kind :str
                                                                         :value "Other commands"}
                                                                        {:kind :sym
                                                                         :name "others"}]}]}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "table.insert"}
                                                            {:kind :sym
                                                             :name "sections"}
                                                            {:kind :list
                                                             :children [{:kind :str
                                                                         :value "Options"}
                                                                        {:kind :sym
                                                                         :name "options"}]}]}
                                                {:kind :var
                                                 :name "width"
                                                 :children [{:kind :int
                                                             :value 0}]}
                                                {:kind :each
                                                 :names ["_" "section"]
                                                 :children [{:kind :call
                                                             :children [{:kind :sym
                                                                         :name "ipairs"}
                                                                        {:kind :sym
                                                                         :name "sections"}]}
                                                            {:kind :set
                                                             :children [{:kind :sym
                                                                         :name "width"}
                                                                        {:kind :call
                                                                         :children [{:kind :sym
                                                                                     :name "math.max"}
                                                                                    {:kind :sym
                                                                                     :name "width"}
                                                                                    {:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "widest"}
                                                                                                {:kind "."
                                                                                                 :children [{:kind :sym
                                                                                                             :name "section"}
                                                                                                            {:kind :int
                                                                                                             :value 2}]}]}]}]}]}
                                                {:kind :each
                                                 :names ["_" "section"]
                                                 :children [{:kind :call
                                                             :children [{:kind :sym
                                                                         :name "ipairs"}
                                                                        {:kind :sym
                                                                         :name "sections"}]}
                                                            {:kind :call
                                                             :children [{:kind :sym
                                                                         :name "table.insert"}
                                                                        {:kind :sym
                                                                         :name "parts"}
                                                                        {:kind ".."
                                                                         :children [{:kind "."
                                                                                     :children [{:kind :sym
                                                                                                 :name "section"}
                                                                                                {:kind :int
                                                                                                 :value 1}]}
                                                                                    {:kind :str
                                                                                     :value ":\n"}
                                                                                    {:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "columns"}
                                                                                                {:kind "."
                                                                                                 :children [{:kind :sym
                                                                                                             :name "section"}
                                                                                                            {:kind :int
                                                                                                             :value 2}]}
                                                                                                {:kind :sym
                                                                                                 :name "width"}]}]}]}]}]}
                                    {:kind :call
                                     :children [{:kind :sym
                                                 :name "table.concat"}
                                                {:kind :sym :name "parts"}
                                                {:kind :str :value "\n\n"}]}]}]}
            {:kind :fn
             :name "command-help"
             :params ["c"]
             :children [{:kind :let
                         :names ["parts"]
                         :children [; parts
                                    {:kind :list
                                     :children [{:kind :sym :name "c.summary"}]}
                                    ; in
                                    {:kind :if
                                     :children [{:kind :sym :name "c.about"}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "table.insert"}
                                                            {:kind :sym
                                                             :name "parts"}
                                                            {:kind :sym
                                                             :name "c.about"}]}]}
                                    {:kind :call
                                     :children [{:kind :sym
                                                 :name "table.insert"}
                                                {:kind :sym :name "parts"}
                                                {:kind ".."
                                                 :children [{:kind :str
                                                             :value "Usage: "}
                                                            {:kind :call
                                                             :children [{:kind :sym
                                                                         :name "usage"}
                                                                        {:kind :sym
                                                                         :name "c"}]}]}]}
                                    {:kind :if
                                     :children [{:kind :sym :name "c.args"}
                                                {:kind :let
                                                 :names ["rows"]
                                                 :children [; rows
                                                            {:kind :list
                                                             :children []}
                                                            ; in
                                                            {:kind :each
                                                             :names ["_" "a"]
                                                             :children [{:kind :call
                                                                         :children [{:kind :sym
                                                                                     :name "ipairs"}
                                                                                    {:kind :sym
                                                                                     :name "c.args"}]}
                                                                        {:kind :call
                                                                         :children [{:kind :sym
                                                                                     :name "table.insert"}
                                                                                    {:kind :sym
                                                                                     :name "rows"}
                                                                                    {:kind :list
                                                                                     :children [{:kind :call
                                                                                                 :children [{:kind :sym
                                                                                                             :name "arg-usage"}
                                                                                                            {:kind :sym
                                                                                                             :name "a"}]}
                                                                                                {:kind :sym
                                                                                                 :name "a.help"}]}]}]}
                                                            {:kind :call
                                                             :children [{:kind :sym
                                                                         :name "table.insert"}
                                                                        {:kind :sym
                                                                         :name "parts"}
                                                                        {:kind ".."
                                                                         :children [{:kind :str
                                                                                     :value "Arguments:\n"}
                                                                                    {:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "columns"}
                                                                                                {:kind :sym
                                                                                                 :name "rows"}]}]}]}]}]}
                                    {:kind :let
                                     :names ["rows"]
                                     :children [; rows
                                                {:kind :list :children []}
                                                ; in
                                                {:kind :each
                                                 :names ["_" "o"]
                                                 :children [{:kind :call
                                                             :children [{:kind :sym
                                                                         :name "ipairs"}
                                                                        {:kind :or
                                                                         :children [{:kind :sym
                                                                                     :name "c.options"}
                                                                                    {:kind :list
                                                                                     :children []}]}]}
                                                            {:kind :call
                                                             :children [{:kind :sym
                                                                         :name "table.insert"}
                                                                        {:kind :sym
                                                                         :name "rows"}
                                                                        {:kind :list
                                                                         :children [{:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "option-usage"}
                                                                                                {:kind :sym
                                                                                                 :name "o"}]}
                                                                                    {:kind :sym
                                                                                     :name "o.help"}]}]}]}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "table.insert"}
                                                            {:kind :sym
                                                             :name "rows"}
                                                            {:kind :list
                                                             :children [{:kind :str
                                                                         :value "-h, --help"}
                                                                        {:kind :str
                                                                         :value "Print help"}]}]}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "table.insert"}
                                                            {:kind :sym
                                                             :name "parts"}
                                                            {:kind ".."
                                                             :children [{:kind :str
                                                                         :value "Options:\n"}
                                                                        {:kind :call
                                                                         :children [{:kind :sym
                                                                                     :name "columns"}
                                                                                    {:kind :sym
                                                                                     :name "rows"}]}]}]}]}
                                    {:kind :call
                                     :children [{:kind :sym
                                                 :name "table.concat"}
                                                {:kind :sym :name "parts"}
                                                {:kind :str :value "\n\n"}]}]}]}
            {:kind :fn
             :name "usage-error"
             :params ["message" "usage-line" "more"]
             :children [{:kind :call
                         :children [{:kind :sym :name "io.stderr.write"}
                                    {:kind :sym :name "io.stderr"}
                                    {:kind ".."
                                     :children [{:kind :str :value "error: "}
                                                {:kind :sym :name "message"}
                                                {:kind :str
                                                 :value "\n\nUsage: "}
                                                {:kind :sym :name "usage-line"}
                                                {:kind :str
                                                 :value "\n\nFor more information, try '"}
                                                {:kind :sym :name "more"}
                                                {:kind :str :value "'.\n"}]}]}
                        {:kind :int :value 2}]}
            {:kind :fn
             :name "guide"
             :params []
             :children [{:kind :let
                         :names ["root" "f"]
                         :children [; root
                                    {:kind :call
                                     :children [{:kind :sym :name "os.getenv"}
                                                {:kind :str :value "AL_ROOT"}]}
                                    ; f
                                    {:kind :if
                                     :children [{:kind :sym :name "root"}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "io.open"}
                                                            {:kind ".."
                                                             :children [{:kind :sym
                                                                         :name "root"}
                                                                        {:kind :str
                                                                         :value "/docs/guide.md"}]}
                                                            {:kind :str
                                                             :value "rb"}]}]}
                                    ; in
                                    {:kind :if
                                     :children [{:kind "="
                                                 :children [{:kind :nil}
                                                            {:kind :sym
                                                             :name "f"}]}
                                                {:kind :do
                                                 :children [{:kind :call
                                                             :children [{:kind :sym
                                                                         :name "io.stderr.write"}
                                                                        {:kind :sym
                                                                         :name "io.stderr"}
                                                                        {:kind :str
                                                                         :value "error: the guide isn't where AL_ROOT says, so run al through bin/al\n"}]}
                                                            {:kind :int
                                                             :value 1}]}
                                                ; else
                                                {:kind :let
                                                 :names ["text"]
                                                 :children [; text
                                                            {:kind :call
                                                             :children [{:kind :sym
                                                                         :name "f.read"}
                                                                        {:kind :sym
                                                                         :name "f"}
                                                                        {:kind :str
                                                                         :value "a"}]}
                                                            ; in
                                                            {:kind :call
                                                             :children [{:kind :sym
                                                                         :name "f.close"}
                                                                        {:kind :sym
                                                                         :name "f"}]}
                                                            {:kind :call
                                                             :children [{:kind :sym
                                                                         :name "io.write"}
                                                                        {:kind :sym
                                                                         :name "text"}]}
                                                            {:kind :int
                                                             :value 0}]}]}]}]}
            {:kind :fn
             :name "split-top"
             :params ["argv" "i" "out"]
             :children [{:kind :let
                         :names ["word"]
                         :children [; word
                                    {:kind "."
                                     :children [{:kind :sym :name "argv"}
                                                {:kind :sym :name "i"}]}
                                    ; in
                                    {:kind :if
                                     :children [{:kind "="
                                                 :children [{:kind :nil}
                                                            {:kind :sym
                                                             :name "word"}]}
                                                {:kind :sym :name "out"}
                                                {:kind "="
                                                 :children [{:kind :sym
                                                             :name "word"}
                                                            {:kind :str
                                                             :value "--db"}]}
                                                {:kind :if
                                                 :children [{:kind "."
                                                             :children [{:kind :sym
                                                                         :name "argv"}
                                                                        {:kind "+"
                                                                         :children [{:kind :sym
                                                                                     :name "i"}
                                                                                    {:kind :int
                                                                                     :value 1}]}]}
                                                            {:kind :do
                                                             :children [{:kind :set
                                                                         :children [{:kind :sym
                                                                                     :name "out.db"}
                                                                                    {:kind "."
                                                                                     :children [{:kind :sym
                                                                                                 :name "argv"}
                                                                                                {:kind "+"
                                                                                                 :children [{:kind :sym
                                                                                                             :name "i"}
                                                                                                            {:kind :int
                                                                                                             :value 1}]}]}]}
                                                                        {:kind :call
                                                                         :children [{:kind :sym
                                                                                     :name "split-top"}
                                                                                    {:kind :sym
                                                                                     :name "argv"}
                                                                                    {:kind "+"
                                                                                     :children [{:kind :sym
                                                                                                 :name "i"}
                                                                                                {:kind :int
                                                                                                 :value 2}]}
                                                                                    {:kind :sym
                                                                                     :name "out"}]}]}
                                                            ; else
                                                            {:kind :do
                                                             :children [{:kind :set
                                                                         :children [{:kind :sym
                                                                                     :name "out.error"}
                                                                                    {:kind :str
                                                                                     :value "a value is required for '--db <FILE>' but none was supplied"}]}
                                                                        {:kind :sym
                                                                         :name "out"}]}]}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "string.find"}
                                                            {:kind :sym
                                                             :name "word"}
                                                            {:kind :str
                                                             :value "^%-%-db="}]}
                                                {:kind :do
                                                 :children [{:kind :set
                                                             :children [{:kind :sym
                                                                         :name "out.db"}
                                                                        {:kind :call
                                                                         :children [{:kind :sym
                                                                                     :name "string.sub"}
                                                                                    {:kind :sym
                                                                                     :name "word"}
                                                                                    {:kind :int
                                                                                     :value 6}]}]}
                                                            {:kind :call
                                                             :children [{:kind :sym
                                                                         :name "split-top"}
                                                                        {:kind :sym
                                                                         :name "argv"}
                                                                        {:kind "+"
                                                                         :children [{:kind :sym
                                                                                     :name "i"}
                                                                                    {:kind :int
                                                                                     :value 1}]}
                                                                        {:kind :sym
                                                                         :name "out"}]}]}
                                                {:kind :or
                                                 :children [{:kind "="
                                                             :children [{:kind :sym
                                                                         :name "word"}
                                                                        {:kind :str
                                                                         :value "-h"}]}
                                                            {:kind "="
                                                             :children [{:kind :sym
                                                                         :name "word"}
                                                                        {:kind :str
                                                                         :value "--help"}]}]}
                                                {:kind :do
                                                 :children [{:kind :set
                                                             :children [{:kind :sym
                                                                         :name "out.help"}
                                                                        {:kind :bool
                                                                         :value true}]}
                                                            {:kind :sym
                                                             :name "out"}]}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "flag?"}
                                                            {:kind :sym
                                                             :name "word"}]}
                                                {:kind :do
                                                 :children [{:kind :set
                                                             :children [{:kind :sym
                                                                         :name "out.error"}
                                                                        {:kind ".."
                                                                         :children [{:kind :str
                                                                                     :value "unexpected argument '"}
                                                                                    {:kind :sym
                                                                                     :name "word"}
                                                                                    {:kind :str
                                                                                     :value "' found"}]}]}
                                                            {:kind :sym
                                                             :name "out"}]}
                                                ; else
                                                {:kind :do
                                                 :children [{:kind :set
                                                             :children [{:kind :sym
                                                                         :name "out.command"}
                                                                        {:kind :sym
                                                                         :name "word"}]}
                                                            {:kind :set
                                                             :children [{:kind :sym
                                                                         :name "out.at"}
                                                                        {:kind :sym
                                                                         :name "i"}]}
                                                            {:kind :sym
                                                             :name "out"}]}]}]}]}
            {:kind :fn
             :name "run-command"
             :params ["c" "db" "words"]
             :children [{:kind :let
                         :names ["parsed"]
                         :children [; parsed
                                    {:kind :call
                                     :children [{:kind :sym :name "parse"}
                                                {:kind :sym :name "c"}
                                                {:kind :sym :name "words"}]}
                                    ; in
                                    {:kind :if
                                     :children [{:kind :sym
                                                 :name "parsed.help"}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "print-line"}
                                                            {:kind :call
                                                             :children [{:kind :sym
                                                                         :name "command-help"}
                                                                        {:kind :sym
                                                                         :name "c"}]}]}
                                                {:kind :sym
                                                 :name "parsed.error"}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "usage-error"}
                                                            {:kind :sym
                                                             :name "parsed.error"}
                                                            {:kind :call
                                                             :children [{:kind :sym
                                                                         :name "usage"}
                                                                        {:kind :sym
                                                                         :name "c"}]}
                                                            {:kind ".."
                                                             :children [{:kind :str
                                                                         :value "al help "}
                                                                        {:kind :sym
                                                                         :name "c.name"}]}]}
                                                {:kind :or
                                                 :children [{:kind "="
                                                             :children [{:kind :nil}
                                                                        {:kind :sym
                                                                         :name "db"}]}
                                                            {:kind "="
                                                             :children [{:kind :sym
                                                                         :name "db"}
                                                                        {:kind :str
                                                                         :value ""}]}]}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "usage-error"}
                                                            {:kind :str
                                                             :value "the following required arguments were not provided:\n  --db <FILE>"}
                                                            {:kind :call
                                                             :children [{:kind :sym
                                                                         :name "usage"}
                                                                        {:kind :sym
                                                                         :name "c"}]}
                                                            {:kind ".."
                                                             :children [{:kind :str
                                                                         :value "al help "}
                                                                        {:kind :sym
                                                                         :name "c.name"}]}]}
                                                ; else
                                                {:kind :let
                                                 :names ["outcome"]
                                                 :children [; outcome
                                                            {:kind :list
                                                             :children [{:kind :call
                                                                         :children [{:kind :sym
                                                                                     :name "pcall"}
                                                                                    {:kind :fn
                                                                                     :params []
                                                                                     :children [{:kind :call
                                                                                                 :children [{:kind :sym
                                                                                                             :name "c.run"}
                                                                                                            {:kind :call
                                                                                                             :children [{:kind :sym
                                                                                                                         :name "store.open"}
                                                                                                                        {:kind :sym
                                                                                                                         :name "db"}]}
                                                                                                            {:kind :sym
                                                                                                             :name "parsed.args"}]}]}]}]}
                                                            ; in
                                                            {:kind :if
                                                             :children [{:kind "."
                                                                         :children [{:kind :sym
                                                                                     :name "outcome"}
                                                                                    {:kind :int
                                                                                     :value 1}]}
                                                                        {:kind "."
                                                                         :children [{:kind :sym
                                                                                     :name "outcome"}
                                                                                    {:kind :int
                                                                                     :value 2}]}
                                                                        ; else
                                                                        {:kind :do
                                                                         :children [{:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "io.stderr.write"}
                                                                                                {:kind :sym
                                                                                                 :name "io.stderr"}
                                                                                                {:kind ".."
                                                                                                 :children [{:kind :str
                                                                                                             :value "error: "}
                                                                                                            {:kind :call
                                                                                                             :children [{:kind :sym
                                                                                                                         :name "tostring"}
                                                                                                                        {:kind "."
                                                                                                                         :children [{:kind :sym
                                                                                                                                     :name "outcome"}
                                                                                                                                    {:kind :int
                                                                                                                                     :value 2}]}]}
                                                                                                            {:kind :str
                                                                                                             :value "\n"}]}]}
                                                                                    {:kind :int
                                                                                     :value 1}]}]}]}]}]}]}
            {:kind :fn
             :params ["argv"]
             :children [{:kind :let
                         :names ["top" "name" "rest"]
                         :children [; top
                                    {:kind :call
                                     :children [{:kind :sym :name "split-top"}
                                                {:kind :sym :name "argv"}
                                                {:kind :int :value 1}
                                                {:kind :table
                                                 :keys []
                                                 :children []}]}
                                    ; name
                                    {:kind :sym :name "top.command"}
                                    ; rest
                                    {:kind :list :children []}
                                    ; in
                                    {:kind :if
                                     :children [{:kind :sym :name "top.at"}
                                                {:kind :for
                                                 :name "i"
                                                 :children [{:kind "+"
                                                             :children [{:kind :sym
                                                                         :name "top.at"}
                                                                        {:kind :int
                                                                         :value 1}]}
                                                            {:kind :length
                                                             :children [{:kind :sym
                                                                         :name "argv"}]}
                                                            {:kind :int
                                                             :value 1}
                                                            {:kind :call
                                                             :children [{:kind :sym
                                                                         :name "table.insert"}
                                                                        {:kind :sym
                                                                         :name "rest"}
                                                                        {:kind "."
                                                                         :children [{:kind :sym
                                                                                     :name "argv"}
                                                                                    {:kind :sym
                                                                                     :name "i"}]}]}]}]}
                                    {:kind :if
                                     :children [{:kind :sym :name "top.error"}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "usage-error"}
                                                            {:kind :sym
                                                             :name "top.error"}
                                                            {:kind :call
                                                             :children [{:kind :sym
                                                                         :name "top-usage"}]}
                                                            {:kind :str
                                                             :value "al help"}]}
                                                {:kind :sym :name "top.help"}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "print-line"}
                                                            {:kind :call
                                                             :children [{:kind :sym
                                                                         :name "top-help"}]}]}
                                                {:kind "="
                                                 :children [{:kind :nil}
                                                            {:kind :sym
                                                             :name "name"}]}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "usage-error"}
                                                            {:kind :str
                                                             :value "al needs a command"}
                                                            {:kind :call
                                                             :children [{:kind :sym
                                                                         :name "top-usage"}]}
                                                            {:kind :str
                                                             :value "al help"}]}
                                                {:kind "="
                                                 :children [{:kind :sym
                                                             :name "name"}
                                                            {:kind :str
                                                             :value "help"}]}
                                                {:kind :let
                                                 :names ["c"]
                                                 :children [; c
                                                            {:kind "."
                                                             :children [{:kind :sym
                                                                         :name "by-name"}
                                                                        {:kind :or
                                                                         :children [{:kind "."
                                                                                     :children [{:kind :sym
                                                                                                 :name "rest"}
                                                                                                {:kind :int
                                                                                                 :value 1}]}
                                                                                    {:kind :str
                                                                                     :value ""}]}]}
                                                            ; in
                                                            {:kind :if
                                                             :children [{:kind "="
                                                                         :children [{:kind :int
                                                                                     :value 0}
                                                                                    {:kind :length
                                                                                     :children [{:kind :sym
                                                                                                 :name "rest"}]}]}
                                                                        {:kind :call
                                                                         :children [{:kind :sym
                                                                                     :name "print-line"}
                                                                                    {:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "top-help"}]}]}
                                                                        {:kind :and
                                                                         :children [{:kind :sym
                                                                                     :name "c"}
                                                                                    {:kind "="
                                                                                     :children [{:kind :int
                                                                                                 :value 1}
                                                                                                {:kind :length
                                                                                                 :children [{:kind :sym
                                                                                                             :name "rest"}]}]}]}
                                                                        {:kind :call
                                                                         :children [{:kind :sym
                                                                                     :name "print-line"}
                                                                                    {:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "command-help"}
                                                                                                {:kind :sym
                                                                                                 :name "c"}]}]}
                                                                        ; else
                                                                        {:kind :call
                                                                         :children [{:kind :sym
                                                                                     :name "usage-error"}
                                                                                    {:kind ".."
                                                                                     :children [{:kind :str
                                                                                                 :value "unrecognized subcommand '"}
                                                                                                {:kind :call
                                                                                                 :children [{:kind :sym
                                                                                                             :name "table.concat"}
                                                                                                            {:kind :sym
                                                                                                             :name "rest"}
                                                                                                            {:kind :str
                                                                                                             :value " "}]}
                                                                                                {:kind :str
                                                                                                 :value "'"}]}
                                                                                    {:kind :str
                                                                                     :value "al help [COMMAND]"}
                                                                                    {:kind :str
                                                                                     :value "al help"}]}]}]}
                                                {:kind :and
                                                 :children [{:kind "="
                                                             :children [{:kind :sym
                                                                         :name "name"}
                                                                        {:kind :str
                                                                         :value "__internal"}]}
                                                            {:kind "="
                                                             :children [{:kind "."
                                                                         :children [{:kind :sym
                                                                                     :name "rest"}
                                                                                    {:kind :int
                                                                                     :value 1}]}
                                                                        {:kind :str
                                                                         :value "skill"}]}
                                                            {:kind "="
                                                             :children [{:kind :int
                                                                         :value 1}
                                                                        {:kind :length
                                                                         :children [{:kind :sym
                                                                                     :name "rest"}]}]}]}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "guide"}]}
                                                {:kind "."
                                                 :children [{:kind :sym
                                                             :name "by-name"}
                                                            {:kind :sym
                                                             :name "name"}]}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "run-command"}
                                                            {:kind "."
                                                             :children [{:kind :sym
                                                                         :name "by-name"}
                                                                        {:kind :sym
                                                                         :name "name"}]}
                                                            {:kind :sym
                                                             :name "top.db"}
                                                            {:kind :sym
                                                             :name "rest"}]}
                                                ; else
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "usage-error"}
                                                            {:kind ".."
                                                             :children [{:kind :str
                                                                         :value "unrecognized subcommand '"}
                                                                        {:kind :sym
                                                                         :name "name"}
                                                                        {:kind :str
                                                                         :value "'"}]}
                                                            {:kind :call
                                                             :children [{:kind :sym
                                                                         :name "top-usage"}]}
                                                            {:kind :str
                                                             :value "al help"}]}]}]}]}]}
