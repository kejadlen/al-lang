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
            {:kind :fn
             :name "leaf?"
             :params ["kind"]
             :children [{:kind :or
                         :children [{:kind "="
                                     :children [{:kind :sym :name "kind"}
                                                {:kind :str :value "int"}]}
                                    {:kind "="
                                     :children [{:kind :sym :name "kind"}
                                                {:kind :str :value "bool"}]}
                                    {:kind "="
                                     :children [{:kind :sym :name "kind"}
                                                {:kind :str :value "str"}]}
                                    {:kind "="
                                     :children [{:kind :sym :name "kind"}
                                                {:kind :str :value "nil"}]}
                                    {:kind "="
                                     :children [{:kind :sym :name "kind"}
                                                {:kind :str :value "sym"}]}]}]}
            {:kind :fn
             :name "kind-key"
             :params ["kind"]
             :children [{:kind :if
                         :children [{:kind :call
                                     :children [{:kind :sym
                                                 :name "string.find"}
                                                {:kind :sym :name "kind"}
                                                {:kind :str
                                                 :value "^[a-z%-]+$"}]}
                                    {:kind ".."
                                     :children [{:kind :str :value ":"}
                                                {:kind :sym :name "kind"}]}
                                    ; else
                                    {:kind ".."
                                     :children [{:kind :str :value "\""}
                                                {:kind :sym :name "kind"}
                                                {:kind :str :value "\""}]}]}]}
            {:kind :fn
             :name "name-list"
             :params ["names"]
             :children [{:kind :let
                         :names ["quoted"]
                         :children [; quoted
                                    {:kind :list :children []}
                                    ; in
                                    {:kind :each
                                     :names ["_" "name"]
                                     :children [{:kind :call
                                                 :children [{:kind :sym
                                                             :name "ipairs"}
                                                            {:kind :sym
                                                             :name "names"}]}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "table.insert"}
                                                            {:kind :sym
                                                             :name "quoted"}
                                                            {:kind ".."
                                                             :children [{:kind :str
                                                                         :value "\""}
                                                                        {:kind :sym
                                                                         :name "name"}
                                                                        {:kind :str
                                                                         :value "\""}]}]}]}
                                    {:kind ".."
                                     :children [{:kind :str :value "["}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "table.concat"}
                                                            {:kind :sym
                                                             :name "quoted"}
                                                            {:kind :str
                                                             :value " "}]}
                                                {:kind :str :value "]"}]}]}]}
            {:kind :fn
             :name "int-literal"
             :params ["v"]
             :children [{:kind :if
                         :children [{:kind "="
                                     :children [{:kind :sym :name "v"}
                                                {:kind :int
                                                 :value (- -9223372036854775807
                                                           1)}]}
                                    {:kind :str
                                     :value "(- -9223372036854775807 1)"}
                                    ; else
                                    {:kind :call
                                     :children [{:kind :sym :name "tostring"}
                                                {:kind :sym :name "v"}]}]}]}
            {:kind :fn
             :name "head"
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
                                                {:kind ".."
                                                 :children [{:kind :str
                                                             :value "{:kind :int :value "}
                                                            {:kind :call
                                                             :children [{:kind :sym
                                                                         :name "int-literal"}
                                                                        {:kind :sym
                                                                         :name "node.value"}]}
                                                            {:kind :str
                                                             :value "}"}]}
                                                {:kind "="
                                                 :children [{:kind :sym
                                                             :name "kind"}
                                                            {:kind :str
                                                             :value "bool"}]}
                                                {:kind ".."
                                                 :children [{:kind :str
                                                             :value "{:kind :bool :value "}
                                                            {:kind :call
                                                             :children [{:kind :sym
                                                                         :name "tostring"}
                                                                        {:kind :sym
                                                                         :name "node.value"}]}
                                                            {:kind :str
                                                             :value "}"}]}
                                                {:kind "="
                                                 :children [{:kind :sym
                                                             :name "kind"}
                                                            {:kind :str
                                                             :value "str"}]}
                                                {:kind ".."
                                                 :children [{:kind :str
                                                             :value "{:kind :str :value "}
                                                            {:kind :call
                                                             :children [{:kind :sym
                                                                         :name "string->fennel"}
                                                                        {:kind :sym
                                                                         :name "node.value"}]}
                                                            {:kind :str
                                                             :value "}"}]}
                                                {:kind "="
                                                 :children [{:kind :sym
                                                             :name "kind"}
                                                            {:kind :str
                                                             :value "nil"}]}
                                                {:kind :str
                                                 :value "{:kind :nil}"}
                                                {:kind "="
                                                 :children [{:kind :sym
                                                             :name "kind"}
                                                            {:kind :str
                                                             :value "sym"}]}
                                                {:kind ".."
                                                 :children [{:kind :str
                                                             :value "{:kind :sym :name \""}
                                                            {:kind :sym
                                                             :name "node.name"}
                                                            {:kind :str
                                                             :value "\"}"}]}
                                                {:kind "="
                                                 :children [{:kind :sym
                                                             :name "kind"}
                                                            {:kind :str
                                                             :value "fn"}]}
                                                {:kind ".."
                                                 :children [{:kind :str
                                                             :value "{:kind :fn"}
                                                            {:kind :if
                                                             :children [{:kind :sym
                                                                         :name "node.name"}
                                                                        {:kind ".."
                                                                         :children [{:kind :str
                                                                                     :value " :name \""}
                                                                                    {:kind :sym
                                                                                     :name "node.name"}
                                                                                    {:kind :str
                                                                                     :value "\""}]}
                                                                        ; else
                                                                        {:kind :str
                                                                         :value ""}]}
                                                            {:kind :str
                                                             :value " :params "}
                                                            {:kind :call
                                                             :children [{:kind :sym
                                                                         :name "name-list"}
                                                                        {:kind :sym
                                                                         :name "node.params"}]}]}
                                                {:kind :or
                                                 :children [{:kind "="
                                                             :children [{:kind :sym
                                                                         :name "kind"}
                                                                        {:kind :str
                                                                         :value "let"}]}
                                                            {:kind "="
                                                             :children [{:kind :sym
                                                                         :name "kind"}
                                                                        {:kind :str
                                                                         :value "each"}]}]}
                                                {:kind ".."
                                                 :children [{:kind :str
                                                             :value "{:kind :"}
                                                            {:kind :sym
                                                             :name "kind"}
                                                            {:kind :str
                                                             :value " :names "}
                                                            {:kind :call
                                                             :children [{:kind :sym
                                                                         :name "name-list"}
                                                                        {:kind :sym
                                                                         :name "node.names"}]}]}
                                                {:kind :or
                                                 :children [{:kind "="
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
                                                                         :value "for"}]}]}
                                                {:kind ".."
                                                 :children [{:kind :str
                                                             :value "{:kind :"}
                                                            {:kind :sym
                                                             :name "kind"}
                                                            {:kind :str
                                                             :value " :name \""}
                                                            {:kind :sym
                                                             :name "node.name"}
                                                            {:kind :str
                                                             :value "\""}]}
                                                {:kind "="
                                                 :children [{:kind :sym
                                                             :name "kind"}
                                                            {:kind :str
                                                             :value "table"}]}
                                                {:kind :let
                                                 :names ["keys"]
                                                 :children [; keys
                                                            {:kind :list
                                                             :children []}
                                                            ; in
                                                            {:kind :each
                                                             :names ["_" "key"]
                                                             :children [{:kind :call
                                                                         :children [{:kind :sym
                                                                                     :name "ipairs"}
                                                                                    {:kind :sym
                                                                                     :name "node.keys"}]}
                                                                        {:kind :call
                                                                         :children [{:kind :sym
                                                                                     :name "table.insert"}
                                                                                    {:kind :sym
                                                                                     :name "keys"}
                                                                                    {:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "string->fennel"}
                                                                                                {:kind :sym
                                                                                                 :name "key"}]}]}]}
                                                            {:kind ".."
                                                             :children [{:kind :str
                                                                         :value "{:kind :table :keys ["}
                                                                        {:kind :call
                                                                         :children [{:kind :sym
                                                                                     :name "table.concat"}
                                                                                    {:kind :sym
                                                                                     :name "keys"}
                                                                                    {:kind :str
                                                                                     :value " "}]}
                                                                        {:kind :str
                                                                         :value "]"}]}]}
                                                ; else
                                                {:kind ".."
                                                 :children [{:kind :str
                                                             :value "{:kind "}
                                                            {:kind :call
                                                             :children [{:kind :sym
                                                                         :name "kind-key"}
                                                                        {:kind :sym
                                                                         :name "kind"}]}]}]}]}]}
            {:kind :fn
             :name "labels-of"
             :params ["node"]
             :children [{:kind :let
                         :names ["labels"]
                         :children [; labels
                                    {:kind :list :children []}
                                    ; in
                                    {:kind :if
                                     :children [{:kind "="
                                                 :children [{:kind :sym
                                                             :name "node.kind"}
                                                            {:kind :str
                                                             :value "let"}]}
                                                {:kind :do
                                                 :children [{:kind :each
                                                             :names ["_"
                                                                     "name"]
                                                             :children [{:kind :call
                                                                         :children [{:kind :sym
                                                                                     :name "ipairs"}
                                                                                    {:kind :sym
                                                                                     :name "node.names"}]}
                                                                        {:kind :call
                                                                         :children [{:kind :sym
                                                                                     :name "table.insert"}
                                                                                    {:kind :sym
                                                                                     :name "labels"}
                                                                                    {:kind ".."
                                                                                     :children [{:kind :str
                                                                                                 :value "; "}
                                                                                                {:kind :sym
                                                                                                 :name "name"}]}]}]}
                                                            {:kind :call
                                                             :children [{:kind :sym
                                                                         :name "table.insert"}
                                                                        {:kind :sym
                                                                         :name "labels"}
                                                                        {:kind :str
                                                                         :value "; in"}]}]}
                                                {:kind "="
                                                 :children [{:kind :sym
                                                             :name "node.kind"}
                                                            {:kind :str
                                                             :value "table"}]}
                                                {:kind :each
                                                 :names ["_" "key"]
                                                 :children [{:kind :call
                                                             :children [{:kind :sym
                                                                         :name "ipairs"}
                                                                        {:kind :sym
                                                                         :name "node.keys"}]}
                                                            {:kind :call
                                                             :children [{:kind :sym
                                                                         :name "table.insert"}
                                                                        {:kind :sym
                                                                         :name "labels"}
                                                                        {:kind ".."
                                                                         :children [{:kind :str
                                                                                     :value "; "}
                                                                                    {:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "string->fennel"}
                                                                                                {:kind :sym
                                                                                                 :name "key"}]}]}]}]}
                                                {:kind "="
                                                 :children [{:kind :sym
                                                             :name "node.kind"}
                                                            {:kind :str
                                                             :value "if"}]}
                                                {:kind :let
                                                 :names ["n"]
                                                 :children [; n
                                                            {:kind :length
                                                             :children [{:kind :sym
                                                                         :name "node.children"}]}
                                                            ; in
                                                            {:kind :if
                                                             :children [{:kind :and
                                                                         :children [{:kind ">="
                                                                                     :children [{:kind :sym
                                                                                                 :name "n"}
                                                                                                {:kind :int
                                                                                                 :value 3}]}
                                                                                    {:kind "="
                                                                                     :children [{:kind :int
                                                                                                 :value 1}
                                                                                                {:kind "%"
                                                                                                 :children [{:kind :sym
                                                                                                             :name "n"}
                                                                                                            {:kind :int
                                                                                                             :value 2}]}]}]}
                                                                        {:kind :set
                                                                         :children [{:kind "."
                                                                                     :children [{:kind :sym
                                                                                                 :name "labels"}
                                                                                                {:kind :sym
                                                                                                 :name "n"}]}
                                                                                    {:kind :str
                                                                                     :value "; else"}]}]}]}]}
                                    {:kind :sym :name "labels"}]}]}
            {:kind :var :name "write-node" :children [{:kind :nil}]}
            {:kind :set
             :children [{:kind :sym :name "write-node"}
                        {:kind :fn
                         :params ["node" "out"]
                         :children [{:kind :call
                                     :children [{:kind :sym
                                                 :name "table.insert"}
                                                {:kind :sym :name "out"}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "head"}
                                                            {:kind :sym
                                                             :name "node"}]}]}
                                    {:kind :if
                                     :children [{:kind :not
                                                 :children [{:kind :call
                                                             :children [{:kind :sym
                                                                         :name "leaf?"}
                                                                        {:kind :sym
                                                                         :name "node.kind"}]}]}
                                                {:kind :if
                                                 :children [{:kind "="
                                                             :children [{:kind :int
                                                                         :value 0}
                                                                        {:kind :length
                                                                         :children [{:kind :sym
                                                                                     :name "node.children"}]}]}
                                                            {:kind :call
                                                             :children [{:kind :sym
                                                                         :name "table.insert"}
                                                                        {:kind :sym
                                                                         :name "out"}
                                                                        {:kind :str
                                                                         :value " :children []}"}]}
                                                            ; else
                                                            {:kind :let
                                                             :names ["labels"]
                                                             :children [; labels
                                                                        {:kind :call
                                                                         :children [{:kind :sym
                                                                                     :name "labels-of"}
                                                                                    {:kind :sym
                                                                                     :name "node"}]}
                                                                        ; in
                                                                        {:kind :call
                                                                         :children [{:kind :sym
                                                                                     :name "table.insert"}
                                                                                    {:kind :sym
                                                                                     :name "out"}
                                                                                    {:kind :str
                                                                                     :value " :children ["}]}
                                                                        {:kind :each
                                                                         :names ["i"
                                                                                 "child"]
                                                                         :children [{:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "ipairs"}
                                                                                                {:kind :sym
                                                                                                 :name "node.children"}]}
                                                                                    {:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "table.insert"}
                                                                                                {:kind :sym
                                                                                                 :name "out"}
                                                                                                {:kind :str
                                                                                                 :value "\n"}]}
                                                                                    {:kind :if
                                                                                     :children [{:kind "."
                                                                                                 :children [{:kind :sym
                                                                                                             :name "labels"}
                                                                                                            {:kind :sym
                                                                                                             :name "i"}]}
                                                                                                {:kind :call
                                                                                                 :children [{:kind :sym
                                                                                                             :name "table.insert"}
                                                                                                            {:kind :sym
                                                                                                             :name "out"}
                                                                                                            {:kind ".."
                                                                                                             :children [{:kind "."
                                                                                                                         :children [{:kind :sym
                                                                                                                                     :name "labels"}
                                                                                                                                    {:kind :sym
                                                                                                                                     :name "i"}]}
                                                                                                                        {:kind :str
                                                                                                                         :value "\n"}]}]}]}
                                                                                    {:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "write-node"}
                                                                                                {:kind :sym
                                                                                                 :name "child"}
                                                                                                {:kind :sym
                                                                                                 :name "out"}]}]}
                                                                        {:kind :call
                                                                         :children [{:kind :sym
                                                                                     :name "table.insert"}
                                                                                    {:kind :sym
                                                                                     :name "out"}
                                                                                    {:kind :str
                                                                                     :value "\n]}"}]}]}]}]}]}]}
            {:kind :fn
             :params ["tree"]
             :children [{:kind :let
                         :names ["out"]
                         :children [; out
                                    {:kind :list :children []}
                                    ; in
                                    {:kind :call
                                     :children [{:kind :sym :name "write-node"}
                                                {:kind :sym :name "tree"}
                                                {:kind :sym :name "out"}]}
                                    {:kind :call
                                     :children [{:kind :sym
                                                 :name "table.concat"}
                                                {:kind :sym :name "out"}]}]}]}]}
