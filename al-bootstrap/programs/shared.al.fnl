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
            {:kind :table
             :keys ["string->fennel" "label-in"]
             :children [; "string->fennel"
                        {:kind :sym :name "string->fennel"}
                        ; "label-in"
                        {:kind :sym :name "label-in"}]}]}
