{:kind :do
 :children [{:kind :fn
             :name "map"
             :params ["f" "xs"]
             :children [{:kind :let
                         :names ["ys"]
                         :children [; ys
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
                                                             :name "ys"}
                                                            {:kind :call
                                                             :children [{:kind :sym
                                                                         :name "f"}
                                                                        {:kind :sym
                                                                         :name "x"}]}]}]}
                                    {:kind :sym :name "ys"}]}]}
            {:kind :fn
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
             :name "plain-forms"
             :children [{:kind :table
                         :keys ["do"
                                "while"
                                "set"
                                "."
                                "+"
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
                         :children [; "do"
                                    {:kind :bool :value true}
                                    ; "while"
                                    {:kind :bool :value true}
                                    ; "set"
                                    {:kind :bool :value true}
                                    ; "."
                                    {:kind :bool :value true}
                                    ; "+"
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
             :name "as-written"
             :params ["name"]
             :children [{:kind :sym :name "name"}]}
            {:kind :var :name "show-node" :children [{:kind :nil}]}
            {:kind :fn
             :name "show-child"
             :params ["node" "i"]
             :children [{:kind :call
                         :children [{:kind :sym :name "show-node"}
                                    {:kind "."
                                     :children [{:kind :sym
                                                 :name "node.children"}
                                                {:kind :sym :name "i"}]}]}]}
            {:kind :fn
             :name "show-step"
             :params ["node"]
             :children [{:kind :let
                         :names ["step"]
                         :children [; step
                                    {:kind "."
                                     :children [{:kind :sym
                                                 :name "node.children"}
                                                {:kind :int :value 3}]}
                                    ; in
                                    {:kind :if
                                     :children [{:kind :and
                                                 :children [{:kind "="
                                                             :children [{:kind :sym
                                                                         :name "step.kind"}
                                                                        {:kind :str
                                                                         :value "int"}]}
                                                            {:kind "="
                                                             :children [{:kind :sym
                                                                         :name "step.value"}
                                                                        {:kind :int
                                                                         :value 1}]}]}
                                                {:kind :str :value ""}
                                                ; else
                                                {:kind ".."
                                                 :children [{:kind :str
                                                             :value " "}
                                                            {:kind :call
                                                             :children [{:kind :sym
                                                                         :name "show-node"}
                                                                        {:kind :sym
                                                                         :name "step"}]}]}]}]}]}
            {:kind :fn
             :name "spaced"
             :params ["node"]
             :children [{:kind :call
                         :children [{:kind :sym :name "table.concat"}
                                    {:kind :call
                                     :children [{:kind :sym :name "map"}
                                                {:kind :sym :name "show-node"}
                                                {:kind :sym
                                                 :name "node.children"}]}
                                    {:kind :str :value " "}]}]}
            {:kind :fn
             :name "spaced-from"
             :params ["node" "i"]
             :children [{:kind :let
                         :names ["parts"]
                         :children [; parts
                                    {:kind :list :children []}
                                    ; in
                                    {:kind :for
                                     :name "j"
                                     :children [{:kind :sym :name "i"}
                                                {:kind :length
                                                 :children [{:kind :sym
                                                             :name "node.children"}]}
                                                {:kind :int :value 1}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "table.insert"}
                                                            {:kind :sym
                                                             :name "parts"}
                                                            {:kind :call
                                                             :children [{:kind :sym
                                                                         :name "show-child"}
                                                                        {:kind :sym
                                                                         :name "node"}
                                                                        {:kind :sym
                                                                         :name "j"}]}]}]}
                                    {:kind :call
                                     :children [{:kind :sym
                                                 :name "table.concat"}
                                                {:kind :sym :name "parts"}
                                                {:kind :str :value " "}]}]}]}
            {:kind :fn
             :name "bindings"
             :params ["node" "names" "spell"]
             :children [{:kind :let
                         :names ["parts"]
                         :children [; parts
                                    {:kind :list :children []}
                                    ; in
                                    {:kind :each
                                     :names ["i" "name"]
                                     :children [{:kind :call
                                                 :children [{:kind :sym
                                                             :name "ipairs"}
                                                            {:kind :sym
                                                             :name "names"}]}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "table.insert"}
                                                            {:kind :sym
                                                             :name "parts"}
                                                            {:kind ".."
                                                             :children [{:kind :call
                                                                         :children [{:kind :sym
                                                                                     :name "spell"}
                                                                                    {:kind :sym
                                                                                     :name "name"}]}
                                                                        {:kind :str
                                                                         :value " "}
                                                                        {:kind :call
                                                                         :children [{:kind :sym
                                                                                     :name "show-child"}
                                                                                    {:kind :sym
                                                                                     :name "node"}
                                                                                    {:kind :sym
                                                                                     :name "i"}]}]}]}]}
                                    {:kind :call
                                     :children [{:kind :sym
                                                 :name "table.concat"}
                                                {:kind :sym :name "parts"}
                                                {:kind :str :value " "}]}]}]}
            {:kind :fn
             :name "show-fn"
             :params ["node"]
             :children [{:kind ".."
                         :children [{:kind :str :value "(fn "}
                                    {:kind :if
                                     :children [{:kind :sym :name "node.name"}
                                                {:kind ".."
                                                 :children [{:kind :sym
                                                             :name "node.name"}
                                                            {:kind :str
                                                             :value " "}]}
                                                ; else
                                                {:kind :str :value ""}]}
                                    {:kind :str :value "["}
                                    {:kind :call
                                     :children [{:kind :sym
                                                 :name "table.concat"}
                                                {:kind :sym
                                                 :name "node.params"}
                                                {:kind :str :value " "}]}
                                    {:kind :str :value "] "}
                                    {:kind :call
                                     :children [{:kind :sym :name "spaced"}
                                                {:kind :sym :name "node"}]}
                                    {:kind :str :value ")"}]}]}
            {:kind :fn
             :name "show-let"
             :params ["node"]
             :children [{:kind ".."
                         :children [{:kind :str :value "(let ["}
                                    {:kind :call
                                     :children [{:kind :sym :name "bindings"}
                                                {:kind :sym :name "node"}
                                                {:kind :sym :name "node.names"}
                                                {:kind :sym :name "as-written"}]}
                                    {:kind :str :value "] "}
                                    {:kind :call
                                     :children [{:kind :sym
                                                 :name "spaced-from"}
                                                {:kind :sym :name "node"}
                                                {:kind "+"
                                                 :children [{:kind :length
                                                             :children [{:kind :sym
                                                                         :name "node.names"}]}
                                                            {:kind :int
                                                             :value 1}]}]}
                                    {:kind :str :value ")"}]}]}
            {:kind :fn
             :name "key->fennel"
             :params ["key"]
             :children [{:kind :if
                         :children [{:kind :call
                                     :children [{:kind :sym
                                                 :name "string.find"}
                                                {:kind :sym :name "key"}
                                                {:kind :str
                                                 :value "^[A-Za-z_][A-Za-z0-9_%-]*$"}]}
                                    {:kind ".."
                                     :children [{:kind :str :value ":"}
                                                {:kind :sym :name "key"}]}
                                    ; else
                                    {:kind :call
                                     :children [{:kind :sym
                                                 :name "string->fennel"}
                                                {:kind :sym :name "key"}]}]}]}
            {:kind :fn
             :name "show-table"
             :params ["node"]
             :children [{:kind ".."
                         :children [{:kind :str :value "{"}
                                    {:kind :call
                                     :children [{:kind :sym :name "bindings"}
                                                {:kind :sym :name "node"}
                                                {:kind :sym :name "node.keys"}
                                                {:kind :sym
                                                 :name "key->fennel"}]}
                                    {:kind :str :value "}"}]}]}
            {:kind :set
             :children [{:kind :sym :name "show-node"}
                        {:kind :fn
                         :params ["node"]
                         :children [{:kind :let
                                     :names ["kind"]
                                     :children [; kind
                                                {:kind :sym :name "node.kind"}
                                                ; in
                                                {:kind :if
                                                 :children [{:kind "="
                                                             :children [{:kind :sym
                                                                         :name "kind"}
                                                                        {:kind :str
                                                                         :value "int"}]}
                                                            {:kind :if
                                                             :children [{:kind "="
                                                                         :children [{:kind :sym
                                                                                     :name "node.value"}
                                                                                    {:kind :int
                                                                                     :value (- -9223372036854775807
                                                                                               1)}]}
                                                                        {:kind :str
                                                                         :value "(- -9223372036854775807 1)"}
                                                                        ; else
                                                                        {:kind :call
                                                                         :children [{:kind :sym
                                                                                     :name "tostring"}
                                                                                    {:kind :sym
                                                                                     :name "node.value"}]}]}
                                                            {:kind "="
                                                             :children [{:kind :sym
                                                                         :name "kind"}
                                                                        {:kind :str
                                                                         :value "bool"}]}
                                                            {:kind :if
                                                             :children [{:kind :sym
                                                                         :name "node.value"}
                                                                        {:kind :str
                                                                         :value "true"}
                                                                        ; else
                                                                        {:kind :str
                                                                         :value "false"}]}
                                                            {:kind "="
                                                             :children [{:kind :sym
                                                                         :name "kind"}
                                                                        {:kind :str
                                                                         :value "str"}]}
                                                            {:kind :call
                                                             :children [{:kind :sym
                                                                         :name "string->fennel"}
                                                                        {:kind :sym
                                                                         :name "node.value"}]}
                                                            {:kind "="
                                                             :children [{:kind :sym
                                                                         :name "kind"}
                                                                        {:kind :str
                                                                         :value "nil"}]}
                                                            {:kind :str
                                                             :value "nil"}
                                                            {:kind "="
                                                             :children [{:kind :sym
                                                                         :name "kind"}
                                                                        {:kind :str
                                                                         :value "sym"}]}
                                                            {:kind :sym
                                                             :name "node.name"}
                                                            {:kind "="
                                                             :children [{:kind :sym
                                                                         :name "kind"}
                                                                        {:kind :str
                                                                         :value "call"}]}
                                                            {:kind ".."
                                                             :children [{:kind :str
                                                                         :value "("}
                                                                        {:kind :call
                                                                         :children [{:kind :sym
                                                                                     :name "spaced"}
                                                                                    {:kind :sym
                                                                                     :name "node"}]}
                                                                        {:kind :str
                                                                         :value ")"}]}
                                                            {:kind "="
                                                             :children [{:kind :sym
                                                                         :name "kind"}
                                                                        {:kind :str
                                                                         :value "if"}]}
                                                            {:kind ".."
                                                             :children [{:kind :str
                                                                         :value "(if "}
                                                                        {:kind :call
                                                                         :children [{:kind :sym
                                                                                     :name "spaced"}
                                                                                    {:kind :sym
                                                                                     :name "node"}]}
                                                                        {:kind :str
                                                                         :value ")"}]}
                                                            {:kind "="
                                                             :children [{:kind :sym
                                                                         :name "kind"}
                                                                        {:kind :str
                                                                         :value "fn"}]}
                                                            {:kind :call
                                                             :children [{:kind :sym
                                                                         :name "show-fn"}
                                                                        {:kind :sym
                                                                         :name "node"}]}
                                                            {:kind "="
                                                             :children [{:kind :sym
                                                                         :name "kind"}
                                                                        {:kind :str
                                                                         :value "let"}]}
                                                            {:kind :call
                                                             :children [{:kind :sym
                                                                         :name "show-let"}
                                                                        {:kind :sym
                                                                         :name "node"}]}
                                                            {:kind "="
                                                             :children [{:kind :sym
                                                                         :name "kind"}
                                                                        {:kind :str
                                                                         :value "local"}]}
                                                            {:kind ".."
                                                             :children [{:kind :str
                                                                         :value "(local "}
                                                                        {:kind :sym
                                                                         :name "node.name"}
                                                                        {:kind :str
                                                                         :value " "}
                                                                        {:kind :call
                                                                         :children [{:kind :sym
                                                                                     :name "show-child"}
                                                                                    {:kind :sym
                                                                                     :name "node"}
                                                                                    {:kind :int
                                                                                     :value 1}]}
                                                                        {:kind :str
                                                                         :value ")"}]}
                                                            {:kind "="
                                                             :children [{:kind :sym
                                                                         :name "kind"}
                                                                        {:kind :str
                                                                         :value "var"}]}
                                                            {:kind ".."
                                                             :children [{:kind :str
                                                                         :value "(var "}
                                                                        {:kind :sym
                                                                         :name "node.name"}
                                                                        {:kind :str
                                                                         :value " "}
                                                                        {:kind :call
                                                                         :children [{:kind :sym
                                                                                     :name "show-child"}
                                                                                    {:kind :sym
                                                                                     :name "node"}
                                                                                    {:kind :int
                                                                                     :value 1}]}
                                                                        {:kind :str
                                                                         :value ")"}]}
                                                            {:kind "="
                                                             :children [{:kind :sym
                                                                         :name "kind"}
                                                                        {:kind :str
                                                                         :value "each"}]}
                                                            {:kind ".."
                                                             :children [{:kind :str
                                                                         :value "(each ["}
                                                                        {:kind :call
                                                                         :children [{:kind :sym
                                                                                     :name "table.concat"}
                                                                                    {:kind :sym
                                                                                     :name "node.names"}
                                                                                    {:kind :str
                                                                                     :value " "}]}
                                                                        {:kind :str
                                                                         :value " "}
                                                                        {:kind :call
                                                                         :children [{:kind :sym
                                                                                     :name "show-child"}
                                                                                    {:kind :sym
                                                                                     :name "node"}
                                                                                    {:kind :int
                                                                                     :value 1}]}
                                                                        {:kind :str
                                                                         :value "] "}
                                                                        {:kind :call
                                                                         :children [{:kind :sym
                                                                                     :name "spaced-from"}
                                                                                    {:kind :sym
                                                                                     :name "node"}
                                                                                    {:kind :int
                                                                                     :value 2}]}
                                                                        {:kind :str
                                                                         :value ")"}]}
                                                            {:kind "="
                                                             :children [{:kind :sym
                                                                         :name "kind"}
                                                                        {:kind :str
                                                                         :value "for"}]}
                                                            {:kind ".."
                                                             :children [{:kind :str
                                                                         :value "(for ["}
                                                                        {:kind :sym
                                                                         :name "node.name"}
                                                                        {:kind :str
                                                                         :value " "}
                                                                        {:kind :call
                                                                         :children [{:kind :sym
                                                                                     :name "show-child"}
                                                                                    {:kind :sym
                                                                                     :name "node"}
                                                                                    {:kind :int
                                                                                     :value 1}]}
                                                                        {:kind :str
                                                                         :value " "}
                                                                        {:kind :call
                                                                         :children [{:kind :sym
                                                                                     :name "show-child"}
                                                                                    {:kind :sym
                                                                                     :name "node"}
                                                                                    {:kind :int
                                                                                     :value 2}]}
                                                                        {:kind :call
                                                                         :children [{:kind :sym
                                                                                     :name "show-step"}
                                                                                    {:kind :sym
                                                                                     :name "node"}]}
                                                                        {:kind :str
                                                                         :value "] "}
                                                                        {:kind :call
                                                                         :children [{:kind :sym
                                                                                     :name "spaced-from"}
                                                                                    {:kind :sym
                                                                                     :name "node"}
                                                                                    {:kind :int
                                                                                     :value 4}]}
                                                                        {:kind :str
                                                                         :value ")"}]}
                                                            {:kind "="
                                                             :children [{:kind :sym
                                                                         :name "kind"}
                                                                        {:kind :str
                                                                         :value "list"}]}
                                                            {:kind ".."
                                                             :children [{:kind :str
                                                                         :value "["}
                                                                        {:kind :call
                                                                         :children [{:kind :sym
                                                                                     :name "spaced"}
                                                                                    {:kind :sym
                                                                                     :name "node"}]}
                                                                        {:kind :str
                                                                         :value "]"}]}
                                                            {:kind "="
                                                             :children [{:kind :sym
                                                                         :name "kind"}
                                                                        {:kind :str
                                                                         :value "table"}]}
                                                            {:kind :call
                                                             :children [{:kind :sym
                                                                         :name "show-table"}
                                                                        {:kind :sym
                                                                         :name "node"}]}
                                                            {:kind "="
                                                             :children [{:kind :sym
                                                                         :name "kind"}
                                                                        {:kind :str
                                                                         :value "length"}]}
                                                            {:kind ".."
                                                             :children [{:kind :str
                                                                         :value "(# "}
                                                                        {:kind :call
                                                                         :children [{:kind :sym
                                                                                     :name "show-child"}
                                                                                    {:kind :sym
                                                                                     :name "node"}
                                                                                    {:kind :int
                                                                                     :value 1}]}
                                                                        {:kind :str
                                                                         :value ")"}]}
                                                            {:kind "."
                                                             :children [{:kind :sym
                                                                         :name "plain-forms"}
                                                                        {:kind :sym
                                                                         :name "kind"}]}
                                                            {:kind ".."
                                                             :children [{:kind :str
                                                                         :value "("}
                                                                        {:kind :sym
                                                                         :name "kind"}
                                                                        {:kind :str
                                                                         :value " "}
                                                                        {:kind :call
                                                                         :children [{:kind :sym
                                                                                     :name "spaced"}
                                                                                    {:kind :sym
                                                                                     :name "node"}]}
                                                                        {:kind :str
                                                                         :value ")"}]}
                                                            ; else
                                                            {:kind ".."
                                                             :children [{:kind :str
                                                                         :value "(unknown-node-kind "}
                                                                        {:kind :call
                                                                         :children [{:kind :sym
                                                                                     :name "string->fennel"}
                                                                                    {:kind :sym
                                                                                     :name "kind"}]}
                                                                        {:kind :str
                                                                         :value ")"}]}]}]}]}]}
            {:kind :sym :name "show-node"}]}
