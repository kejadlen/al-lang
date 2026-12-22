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
             :name "label-in"
             :params ["parent" "i"]
             :children [{:kind :let
                         :names ["kind" "role"]
                         :children [; kind
                                    {:kind :sym :name "parent.kind"}
                                    ; role
                                    {:kind :if
                                     :children [{:kind "="
                                                 :children [{:kind :sym
                                                             :name "kind"}
                                                            {:kind :str
                                                             :value "let"}]}
                                                {:kind :or
                                                 :children [{:kind "."
                                                             :children [{:kind :sym
                                                                         :name "parent.names"}
                                                                        {:kind :sym
                                                                         :name "i"}]}
                                                            {:kind :str
                                                             :value "body"}]}
                                                {:kind "="
                                                 :children [{:kind :sym
                                                             :name "kind"}
                                                            {:kind :str
                                                             :value "table"}]}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "string->fennel"}
                                                            {:kind "."
                                                             :children [{:kind :sym
                                                                         :name "parent.keys"}
                                                                        {:kind :sym
                                                                         :name "i"}]}]}
                                                {:kind "="
                                                 :children [{:kind :sym
                                                             :name "kind"}
                                                            {:kind :str
                                                             :value "each"}]}
                                                {:kind :if
                                                 :children [{:kind "="
                                                             :children [{:kind :sym
                                                                         :name "i"}
                                                                        {:kind :int
                                                                         :value 1}]}
                                                            {:kind :str
                                                             :value "iterator"}
                                                            ; else
                                                            {:kind :str
                                                             :value "body"}]}
                                                {:kind "="
                                                 :children [{:kind :sym
                                                             :name "kind"}
                                                            {:kind :str
                                                             :value "for"}]}
                                                {:kind :or
                                                 :children [{:kind "."
                                                             :children [{:kind :list
                                                                         :children [{:kind :str
                                                                                     :value "start"}
                                                                                    {:kind :str
                                                                                     :value "stop"}
                                                                                    {:kind :str
                                                                                     :value "step"}]}
                                                                        {:kind :sym
                                                                         :name "i"}]}
                                                            {:kind :str
                                                             :value "body"}]}
                                                {:kind "="
                                                 :children [{:kind :sym
                                                             :name "kind"}
                                                            {:kind :str
                                                             :value "set"}]}
                                                {:kind :if
                                                 :children [{:kind "="
                                                             :children [{:kind :sym
                                                                         :name "i"}
                                                                        {:kind :int
                                                                         :value 1}]}
                                                            {:kind :str
                                                             :value "target"}
                                                            ; else
                                                            {:kind :str
                                                             :value "value"}]}
                                                {:kind "="
                                                 :children [{:kind :sym
                                                             :name "kind"}
                                                            {:kind :str
                                                             :value "if"}]}
                                                {:kind :let
                                                 :names ["n"]
                                                 :children [; n
                                                            {:kind :length
                                                             :children [{:kind :sym
                                                                         :name "parent.children"}]}
                                                            ; in
                                                            {:kind :if
                                                             :children [{:kind :and
                                                                         :children [{:kind "="
                                                                                     :children [{:kind :sym
                                                                                                 :name "i"}
                                                                                                {:kind :sym
                                                                                                 :name "n"}]}
                                                                                    {:kind ">="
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
                                                                        {:kind :str
                                                                         :value "else"}
                                                                        {:kind "="
                                                                         :children [{:kind :int
                                                                                     :value 1}
                                                                                    {:kind "%"
                                                                                     :children [{:kind :sym
                                                                                                 :name "i"}
                                                                                                {:kind :int
                                                                                                 :value 2}]}]}
                                                                        {:kind :str
                                                                         :value "cond"}
                                                                        ; else
                                                                        {:kind :str
                                                                         :value "then"}]}]}]}
                                    ; in
                                    {:kind :if
                                     :children [{:kind :sym :name "role"}
                                                {:kind ".."
                                                 :children [{:kind :sym
                                                             :name "i"}
                                                            {:kind :str
                                                             :value " "}
                                                            {:kind :sym
                                                             :name "role"}
                                                            {:kind :str
                                                             :value ": "}]}
                                                ; else
                                                {:kind ".."
                                                 :children [{:kind :sym
                                                             :name "i"}
                                                            {:kind :str
                                                             :value ": "}]}]}]}]}
            {:kind :fn
             :name "line-text"
             :params ["node"]
             :children [{:kind :let
                         :names ["kind" "names"]
                         :children [; kind
                                    {:kind :sym :name "node.kind"}
                                    ; names
                                    {:kind :fn
                                     :params ["xs"]
                                     :children [{:kind ".."
                                                 :children [{:kind :str
                                                             :value "["}
                                                            {:kind :call
                                                             :children [{:kind :sym
                                                                         :name "table.concat"}
                                                                        {:kind :sym
                                                                         :name "xs"}
                                                                        {:kind :str
                                                                         :value " "}]}
                                                            {:kind :str
                                                             :value "]"}]}]}
                                    ; in
                                    {:kind :if
                                     :children [{:kind :or
                                                 :children [{:kind "="
                                                             :children [{:kind :sym
                                                                         :name "kind"}
                                                                        {:kind :str
                                                                         :value "int"}]}
                                                            {:kind "="
                                                             :children [{:kind :sym
                                                                         :name "kind"}
                                                                        {:kind :str
                                                                         :value "bool"}]}]}
                                                {:kind ".."
                                                 :children [{:kind :sym
                                                             :name "kind"}
                                                            {:kind :str
                                                             :value " "}
                                                            {:kind :call
                                                             :children [{:kind :sym
                                                                         :name "tostring"}
                                                                        {:kind :sym
                                                                         :name "node.value"}]}]}
                                                {:kind "="
                                                 :children [{:kind :sym
                                                             :name "kind"}
                                                            {:kind :str
                                                             :value "str"}]}
                                                {:kind ".."
                                                 :children [{:kind :str
                                                             :value "str "}
                                                            {:kind :call
                                                             :children [{:kind :sym
                                                                         :name "string->fennel"}
                                                                        {:kind :sym
                                                                         :name "node.value"}]}]}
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
                                                                         :value "for"}]}]}
                                                {:kind ".."
                                                 :children [{:kind :sym
                                                             :name "kind"}
                                                            {:kind :str
                                                             :value " "}
                                                            {:kind :sym
                                                             :name "node.name"}]}
                                                {:kind "="
                                                 :children [{:kind :sym
                                                             :name "kind"}
                                                            {:kind :str
                                                             :value "fn"}]}
                                                {:kind ".."
                                                 :children [{:kind :str
                                                             :value "fn "}
                                                            {:kind :if
                                                             :children [{:kind :sym
                                                                         :name "node.name"}
                                                                        {:kind ".."
                                                                         :children [{:kind :sym
                                                                                     :name "node.name"}
                                                                                    {:kind :str
                                                                                     :value " "}]}
                                                                        ; else
                                                                        {:kind :str
                                                                         :value ""}]}
                                                            {:kind :call
                                                             :children [{:kind :sym
                                                                         :name "names"}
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
                                                 :children [{:kind :sym
                                                             :name "kind"}
                                                            {:kind :str
                                                             :value " "}
                                                            {:kind :call
                                                             :children [{:kind :sym
                                                                         :name "names"}
                                                                        {:kind :sym
                                                                         :name "node.names"}]}]}
                                                ; else
                                                {:kind :sym :name "kind"}]}]}]}
            {:kind :fn
             :name "render"
             :params ["lines"]
             :children [{:kind :var
                         :name "width"
                         :children [{:kind :int :value 0}]}
                        {:kind :each
                         :names ["_" "line"]
                         :children [{:kind :call
                                     :children [{:kind :sym :name "ipairs"}
                                                {:kind :sym :name "lines"}]}
                                    {:kind :let
                                     :names ["n"]
                                     :children [; n
                                                {:kind :length
                                                 :children [{:kind :call
                                                             :children [{:kind :sym
                                                                         :name "tostring"}
                                                                        {:kind :sym
                                                                         :name "line.id"}]}]}
                                                ; in
                                                {:kind :if
                                                 :children [{:kind ">"
                                                             :children [{:kind :sym
                                                                         :name "n"}
                                                                        {:kind :sym
                                                                         :name "width"}]}
                                                            {:kind :set
                                                             :children [{:kind :sym
                                                                         :name "width"}
                                                                        {:kind :sym
                                                                         :name "n"}]}]}]}]}
                        {:kind :let
                         :names ["out"]
                         :children [; out
                                    {:kind :list :children []}
                                    ; in
                                    {:kind :each
                                     :names ["_" "line"]
                                     :children [{:kind :call
                                                 :children [{:kind :sym
                                                             :name "ipairs"}
                                                            {:kind :sym
                                                             :name "lines"}]}
                                                {:kind :let
                                                 :names ["id"]
                                                 :children [; id
                                                            {:kind :call
                                                             :children [{:kind :sym
                                                                         :name "tostring"}
                                                                        {:kind :sym
                                                                         :name "line.id"}]}
                                                            ; in
                                                            {:kind :call
                                                             :children [{:kind :sym
                                                                         :name "table.insert"}
                                                                        {:kind :sym
                                                                         :name "out"}
                                                                        {:kind ".."
                                                                         :children [{:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "string.rep"}
                                                                                                {:kind :str
                                                                                                 :value " "}
                                                                                                {:kind :-
                                                                                                 :children [{:kind :sym
                                                                                                             :name "width"}
                                                                                                            {:kind :length
                                                                                                             :children [{:kind :sym
                                                                                                                         :name "id"}]}]}]}
                                                                                    {:kind :sym
                                                                                     :name "id"}
                                                                                    {:kind :str
                                                                                     :value " "}
                                                                                    {:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "string.rep"}
                                                                                                {:kind :str
                                                                                                 :value "  "}
                                                                                                {:kind :sym
                                                                                                 :name "line.depth"}]}
                                                                                    {:kind :sym
                                                                                     :name "line.label"}
                                                                                    {:kind :sym
                                                                                     :name "line.text"}]}]}]}]}
                                    {:kind :call
                                     :children [{:kind :sym
                                                 :name "table.concat"}
                                                {:kind :sym :name "out"}
                                                {:kind :str :value "\n"}]}]}]}
            {:kind :fn
             :name "cut-text"
             :params ["n"]
             :children [{:kind ".."
                         :children [{:kind :str :value " ... ("}
                                    {:kind :sym :name "n"}
                                    {:kind :if
                                     :children [{:kind "="
                                                 :children [{:kind :sym
                                                             :name "n"}
                                                            {:kind :int
                                                             :value 1}]}
                                                {:kind :str :value " child)"}
                                                ; else
                                                {:kind :str
                                                 :value " children)"}]}]}]}
            {:kind :var :name "outline-node" :children [{:kind :nil}]}
            {:kind :set
             :children [{:kind :sym :name "outline-node"}
                        {:kind :fn
                         :params ["node" "depth" "label" "max-depth" "lines"]
                         :children [{:kind :let
                                     :names ["children" "cut"]
                                     :children [; children
                                                {:kind :or
                                                 :children [{:kind :sym
                                                             :name "node.children"}
                                                            {:kind :list
                                                             :children []}]}
                                                ; cut
                                                {:kind :and
                                                 :children [{:kind :sym
                                                             :name "max-depth"}
                                                            {:kind ">="
                                                             :children [{:kind :sym
                                                                         :name "depth"}
                                                                        {:kind :sym
                                                                         :name "max-depth"}]}
                                                            {:kind "<"
                                                             :children [{:kind :int
                                                                         :value 0}
                                                                        {:kind :length
                                                                         :children [{:kind :sym
                                                                                     :name "children"}]}]}]}
                                                ; in
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "table.insert"}
                                                            {:kind :sym
                                                             :name "lines"}
                                                            {:kind :table
                                                             :keys ["id"
                                                                    "depth"
                                                                    "label"
                                                                    "text"]
                                                             :children [; "id"
                                                                        {:kind :sym
                                                                         :name "node.id"}
                                                                        ; "depth"
                                                                        {:kind :sym
                                                                         :name "depth"}
                                                                        ; "label"
                                                                        {:kind :sym
                                                                         :name "label"}
                                                                        ; "text"
                                                                        {:kind ".."
                                                                         :children [{:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "line-text"}
                                                                                                {:kind :sym
                                                                                                 :name "node"}]}
                                                                                    {:kind :if
                                                                                     :children [{:kind :sym
                                                                                                 :name "cut"}
                                                                                                {:kind :call
                                                                                                 :children [{:kind :sym
                                                                                                             :name "cut-text"}
                                                                                                            {:kind :length
                                                                                                             :children [{:kind :sym
                                                                                                                         :name "children"}]}]}
                                                                                                ; else
                                                                                                {:kind :str
                                                                                                 :value ""}]}]}]}]}
                                                {:kind :if
                                                 :children [{:kind :not
                                                             :children [{:kind :sym
                                                                         :name "cut"}]}
                                                            {:kind :each
                                                             :names ["i"
                                                                     "child"]
                                                             :children [{:kind :call
                                                                         :children [{:kind :sym
                                                                                     :name "ipairs"}
                                                                                    {:kind :sym
                                                                                     :name "children"}]}
                                                                        {:kind :call
                                                                         :children [{:kind :sym
                                                                                     :name "outline-node"}
                                                                                    {:kind :sym
                                                                                     :name "child"}
                                                                                    {:kind "+"
                                                                                     :children [{:kind :sym
                                                                                                 :name "depth"}
                                                                                                {:kind :int
                                                                                                 :value 1}]}
                                                                                    {:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "label-in"}
                                                                                                {:kind :sym
                                                                                                 :name "node"}
                                                                                                {:kind :sym
                                                                                                 :name "i"}]}
                                                                                    {:kind :sym
                                                                                     :name "max-depth"}
                                                                                    {:kind :sym
                                                                                     :name "lines"}]}]}]}]}]}]}
            {:kind :fn
             :name "chain-text"
             :params ["chain"]
             :children [{:kind :var
                         :name "label"
                         :children [{:kind :str :value ""}]}
                        {:kind :let
                         :names ["lines"]
                         :children [; lines
                                    {:kind :list :children []}
                                    ; in
                                    {:kind :each
                                     :names ["i" "node"]
                                     :children [{:kind :call
                                                 :children [{:kind :sym
                                                             :name "ipairs"}
                                                            {:kind :sym
                                                             :name "chain"}]}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "table.insert"}
                                                            {:kind :sym
                                                             :name "lines"}
                                                            {:kind :table
                                                             :keys ["id"
                                                                    "depth"
                                                                    "label"
                                                                    "text"]
                                                             :children [; "id"
                                                                        {:kind :sym
                                                                         :name "node.id"}
                                                                        ; "depth"
                                                                        {:kind :-
                                                                         :children [{:kind :sym
                                                                                     :name "i"}
                                                                                    {:kind :int
                                                                                     :value 1}]}
                                                                        ; "label"
                                                                        {:kind :sym
                                                                         :name "label"}
                                                                        ; "text"
                                                                        {:kind :call
                                                                         :children [{:kind :sym
                                                                                     :name "line-text"}
                                                                                    {:kind :sym
                                                                                     :name "node"}]}]}]}
                                                {:kind :set
                                                 :children [{:kind :sym
                                                             :name "label"}
                                                            {:kind :if
                                                             :children [{:kind :sym
                                                                         :name "node.position"}
                                                                        {:kind :call
                                                                         :children [{:kind :sym
                                                                                     :name "label-in"}
                                                                                    {:kind :sym
                                                                                     :name "node"}
                                                                                    {:kind :sym
                                                                                     :name "node.position"}]}
                                                                        ; else
                                                                        {:kind :str
                                                                         :value ""}]}]}]}
                                    {:kind :call
                                     :children [{:kind :sym :name "render"}
                                                {:kind :sym :name "lines"}]}]}]}
            {:kind :fn
             :name "paths-text"
             :params ["request"]
             :children [{:kind :let
                         :names ["blocks" "total"]
                         :children [; blocks
                                    {:kind :list :children []}
                                    ; total
                                    {:kind :length
                                     :children [{:kind :sym
                                                 :name "request.chains"}]}
                                    ; in
                                    {:kind :each
                                     :names ["i" "chain"]
                                     :children [{:kind :call
                                                 :children [{:kind :sym
                                                             :name "ipairs"}
                                                            {:kind :sym
                                                             :name "request.chains"}]}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "table.insert"}
                                                            {:kind :sym
                                                             :name "blocks"}
                                                            {:kind ".."
                                                             :children [{:kind :if
                                                                         :children [{:kind ">"
                                                                                     :children [{:kind :sym
                                                                                                 :name "total"}
                                                                                                {:kind :int
                                                                                                 :value 1}]}
                                                                                    {:kind ".."
                                                                                     :children [{:kind :str
                                                                                                 :value "path "}
                                                                                                {:kind :sym
                                                                                                 :name "i"}
                                                                                                {:kind :str
                                                                                                 :value " of "}
                                                                                                {:kind :sym
                                                                                                 :name "total"}
                                                                                                {:kind :str
                                                                                                 :value "\n"}]}
                                                                                    ; else
                                                                                    {:kind :str
                                                                                     :value ""}]}
                                                                        {:kind :call
                                                                         :children [{:kind :sym
                                                                                     :name "chain-text"}
                                                                                    {:kind :sym
                                                                                     :name "chain"}]}]}]}]}
                                    {:kind ".."
                                     :children [{:kind :call
                                                 :children [{:kind :sym
                                                             :name "table.concat"}
                                                            {:kind :sym
                                                             :name "blocks"}
                                                            {:kind :str
                                                             :value "\n\n"}]}
                                                {:kind :if
                                                 :children [{:kind :sym
                                                             :name "request.more"}
                                                            {:kind ".."
                                                             :children [{:kind :str
                                                                         :value "\n\nmore than "}
                                                                        {:kind :sym
                                                                         :name "request.limit"}
                                                                        {:kind :str
                                                                         :value " paths; the rest are left out"}]}
                                                            ; else
                                                            {:kind :str
                                                             :value ""}]}]}]}]}
            {:kind :fn
             :name "count-node"
             :params ["node" "counts"]
             :children [{:kind :set
                         :children [{:kind "."
                                     :children [{:kind :sym :name "counts"}
                                                {:kind :sym :name "node.kind"}]}
                                    {:kind "+"
                                     :children [{:kind :int :value 1}
                                                {:kind :or
                                                 :children [{:kind "."
                                                             :children [{:kind :sym
                                                                         :name "counts"}
                                                                        {:kind :sym
                                                                         :name "node.kind"}]}
                                                            {:kind :int
                                                             :value 0}]}]}]}
                        {:kind :each
                         :names ["_" "child"]
                         :children [{:kind :call
                                     :children [{:kind :sym :name "ipairs"}
                                                {:kind :or
                                                 :children [{:kind :sym
                                                             :name "node.children"}
                                                            {:kind :list
                                                             :children []}]}]}
                                    {:kind :call
                                     :children [{:kind :sym :name "count-node"}
                                                {:kind :sym :name "child"}
                                                {:kind :sym :name "counts"}]}]}]}
            {:kind :fn
             :name "counts-text"
             :params ["tree"]
             :children [{:kind :let
                         :names ["counts" "kinds" "lines"]
                         :children [; counts
                                    {:kind :table :keys [] :children []}
                                    ; kinds
                                    {:kind :list :children []}
                                    ; lines
                                    {:kind :list :children []}
                                    ; in
                                    {:kind :call
                                     :children [{:kind :sym :name "count-node"}
                                                {:kind :sym :name "tree"}
                                                {:kind :sym :name "counts"}]}
                                    {:kind :each
                                     :names ["kind" "_"]
                                     :children [{:kind :call
                                                 :children [{:kind :sym
                                                             :name "pairs"}
                                                            {:kind :sym
                                                             :name "counts"}]}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "table.insert"}
                                                            {:kind :sym
                                                             :name "kinds"}
                                                            {:kind :sym
                                                             :name "kind"}]}]}
                                    {:kind :call
                                     :children [{:kind :sym :name "table.sort"}
                                                {:kind :sym :name "kinds"}]}
                                    {:kind :each
                                     :names ["_" "kind"]
                                     :children [{:kind :call
                                                 :children [{:kind :sym
                                                             :name "ipairs"}
                                                            {:kind :sym
                                                             :name "kinds"}]}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "table.insert"}
                                                            {:kind :sym
                                                             :name "lines"}
                                                            {:kind ".."
                                                             :children [{:kind :sym
                                                                         :name "kind"}
                                                                        {:kind :str
                                                                         :value " "}
                                                                        {:kind "."
                                                                         :children [{:kind :sym
                                                                                     :name "counts"}
                                                                                    {:kind :sym
                                                                                     :name "kind"}]}]}]}]}
                                    {:kind :call
                                     :children [{:kind :sym
                                                 :name "table.concat"}
                                                {:kind :sym :name "lines"}
                                                {:kind :str :value "\n"}]}]}]}
            {:kind :fn
             :params ["request"]
             :children [{:kind :if
                         :children [{:kind :sym :name "request.count"}
                                    {:kind :call
                                     :children [{:kind :sym
                                                 :name "counts-text"}
                                                {:kind :sym
                                                 :name "request.count"}]}
                                    {:kind :sym :name "request.chains"}
                                    {:kind :call
                                     :children [{:kind :sym :name "paths-text"}
                                                {:kind :sym :name "request"}]}
                                    ; else
                                    {:kind :let
                                     :names ["lines"]
                                     :children [; lines
                                                {:kind :list :children []}
                                                ; in
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "outline-node"}
                                                            {:kind :sym
                                                             :name "request.tree"}
                                                            {:kind :int
                                                             :value 0}
                                                            {:kind :str
                                                             :value ""}
                                                            {:kind :sym
                                                             :name "request.max-depth"}
                                                            {:kind :sym
                                                             :name "lines"}]}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "render"}
                                                            {:kind :sym
                                                             :name "lines"}]}]}]}]}]}
