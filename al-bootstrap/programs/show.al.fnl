{:kind :let :names ["range-map" "map" "join-from" "join" "cat" "show-child" "spaced" "show-let" "show-node"]
 :children [{:kind :fn :params ["f" "i" "n"]
             :children [{:kind :if
                         :children [{:kind :op :op ">"
                                     :children [{:kind :var :name "i"}
                                                {:kind :var :name "n"}]}
                                    {:kind :list
                                     :children []}
                                    {:kind :concat
                                     :children [{:kind :list
                                                 :children [{:kind :call
                                                             :children [{:kind :var :name "f"}
                                                                        {:kind :var :name "i"}]}]}
                                                {:kind :call
                                                 :children [{:kind :var :name "range-map"}
                                                            {:kind :var :name "f"}
                                                            {:kind :op :op "+"
                                                             :children [{:kind :var :name "i"}
                                                                        {:kind :int :value 1}]}
                                                            {:kind :var :name "n"}]}]}]}]}
            {:kind :fn :params ["f" "xs"]
             :children [{:kind :call
                         :children [{:kind :var :name "range-map"}
                                    {:kind :fn :params ["i"]
                                     :children [{:kind :call
                                                 :children [{:kind :var :name "f"}
                                                            {:kind :index
                                                             :children [{:kind :var :name "xs"}
                                                                        {:kind :var :name "i"}]}]}]}
                                    {:kind :int :value 1}
                                    {:kind :length
                                     :children [{:kind :var :name "xs"}]}]}]}
            {:kind :fn :params ["xs" "sep" "i"]
             :children [{:kind :if
                         :children [{:kind :op :op "=="
                                     :children [{:kind :var :name "i"}
                                                {:kind :length
                                                 :children [{:kind :var :name "xs"}]}]}
                                    {:kind :index
                                     :children [{:kind :var :name "xs"}
                                                {:kind :var :name "i"}]}
                                    {:kind :strop :op ".."
                                     :children [{:kind :index
                                                 :children [{:kind :var :name "xs"}
                                                            {:kind :var :name "i"}]}
                                                {:kind :strop :op ".."
                                                 :children [{:kind :var :name "sep"}
                                                            {:kind :call
                                                             :children [{:kind :var :name "join-from"}
                                                                        {:kind :var :name "xs"}
                                                                        {:kind :var :name "sep"}
                                                                        {:kind :op :op "+"
                                                                         :children [{:kind :var :name "i"}
                                                                                    {:kind :int :value 1}]}]}]}]}]}]}
            {:kind :fn :params ["xs" "sep"]
             :children [{:kind :if
                         :children [{:kind :op :op "=="
                                     :children [{:kind :length
                                                 :children [{:kind :var :name "xs"}]}
                                                {:kind :int :value 0}]}
                                    {:kind :str :value ""}
                                    {:kind :call
                                     :children [{:kind :var :name "join-from"}
                                                {:kind :var :name "xs"}
                                                {:kind :var :name "sep"}
                                                {:kind :int :value 1}]}]}]}
            {:kind :fn :params ["parts"]
             :children [{:kind :call
                         :children [{:kind :var :name "join"}
                                    {:kind :var :name "parts"}
                                    {:kind :str :value ""}]}]}
            {:kind :fn :params ["node" "i"]
             :children [{:kind :call
                         :children [{:kind :var :name "show-node"}
                                    {:kind :index
                                     :children [{:kind :field :name "children"
                                                 :children [{:kind :var :name "node"}]}
                                                {:kind :var :name "i"}]}]}]}
            {:kind :fn :params ["node"]
             :children [{:kind :call
                         :children [{:kind :var :name "join"}
                                    {:kind :call
                                     :children [{:kind :var :name "map"}
                                                {:kind :var :name "show-node"}
                                                {:kind :field :name "children"
                                                 :children [{:kind :var :name "node"}]}]}
                                    {:kind :str :value " "}]}]}
            {:kind :fn :params ["node"]
             :children [{:kind :let :names ["names" "n" "pairs"]
                         :children [{:kind :field :name "names"
                                     :children [{:kind :var :name "node"}]}
                                    {:kind :length
                                     :children [{:kind :var :name "names"}]}
                                    {:kind :call
                                     :children [{:kind :var :name "range-map"}
                                                {:kind :fn :params ["i"]
                                                 :children [{:kind :call
                                                             :children [{:kind :var :name "cat"}
                                                                        {:kind :list
                                                                         :children [{:kind :index
                                                                                     :children [{:kind :var :name "names"}
                                                                                                {:kind :var :name "i"}]}
                                                                                    {:kind :str :value " "}
                                                                                    {:kind :call
                                                                                     :children [{:kind :var :name "show-child"}
                                                                                                {:kind :var :name "node"}
                                                                                                {:kind :var :name "i"}]}]}]}]}
                                                {:kind :int :value 1}
                                                {:kind :var :name "n"}]}
                                    {:kind :call
                                     :children [{:kind :var :name "cat"}
                                                {:kind :list
                                                 :children [{:kind :str :value "(let ["}
                                                            {:kind :call
                                                             :children [{:kind :var :name "join"}
                                                                        {:kind :var :name "pairs"}
                                                                        {:kind :str :value " "}]}
                                                            {:kind :str :value "] "}
                                                            {:kind :call
                                                             :children [{:kind :var :name "show-child"}
                                                                        {:kind :var :name "node"}
                                                                        {:kind :op :op "+"
                                                                         :children [{:kind :var :name "n"}
                                                                                    {:kind :int :value 1}]}]}
                                                            {:kind :str :value ")"}]}]}]}]}
            {:kind :fn :params ["node"]
             :children [{:kind :let :names ["kind"]
                         :children [{:kind :field :name "kind"
                                     :children [{:kind :var :name "node"}]}
                                    {:kind :if
                                     :children [{:kind :op :op "=="
                                                 :children [{:kind :var :name "kind"}
                                                            {:kind :str :value "int"}]}
                                                {:kind :strop :op "int->string"
                                                 :children [{:kind :field :name "value"
                                                             :children [{:kind :var :name "node"}]}]}
                                                {:kind :if
                                                 :children [{:kind :op :op "=="
                                                             :children [{:kind :var :name "kind"}
                                                                        {:kind :str :value "bool"}]}
                                                            {:kind :if
                                                             :children [{:kind :field :name "value"
                                                                         :children [{:kind :var :name "node"}]}
                                                                        {:kind :str :value "true"}
                                                                        {:kind :str :value "false"}]}
                                                            {:kind :if
                                                             :children [{:kind :op :op "=="
                                                                         :children [{:kind :var :name "kind"}
                                                                                    {:kind :str :value "op"}]}
                                                                        {:kind :call
                                                                         :children [{:kind :var :name "cat"}
                                                                                    {:kind :list
                                                                                     :children [{:kind :str :value "("}
                                                                                                {:kind :field :name "op"
                                                                                                 :children [{:kind :var :name "node"}]}
                                                                                                {:kind :str :value " "}
                                                                                                {:kind :call
                                                                                                 :children [{:kind :var :name "spaced"}
                                                                                                            {:kind :var :name "node"}]}
                                                                                                {:kind :str :value ")"}]}]}
                                                                        {:kind :if
                                                                         :children [{:kind :op :op "=="
                                                                                     :children [{:kind :var :name "kind"}
                                                                                                {:kind :str :value "if"}]}
                                                                                    {:kind :call
                                                                                     :children [{:kind :var :name "cat"}
                                                                                                {:kind :list
                                                                                                 :children [{:kind :str :value "(if "}
                                                                                                            {:kind :call
                                                                                                             :children [{:kind :var :name "spaced"}
                                                                                                                        {:kind :var :name "node"}]}
                                                                                                            {:kind :str :value ")"}]}]}
                                                                                    {:kind :if
                                                                                     :children [{:kind :op :op "=="
                                                                                                 :children [{:kind :var :name "kind"}
                                                                                                            {:kind :str :value "fn"}]}
                                                                                                {:kind :call
                                                                                                 :children [{:kind :var :name "cat"}
                                                                                                            {:kind :list
                                                                                                             :children [{:kind :str :value "(fn ["}
                                                                                                                        {:kind :call
                                                                                                                         :children [{:kind :var :name "join"}
                                                                                                                                    {:kind :field :name "params"
                                                                                                                                     :children [{:kind :var :name "node"}]}
                                                                                                                                    {:kind :str :value " "}]}
                                                                                                                        {:kind :str :value "] "}
                                                                                                                        {:kind :call
                                                                                                                         :children [{:kind :var :name "show-child"}
                                                                                                                                    {:kind :var :name "node"}
                                                                                                                                    {:kind :int :value 1}]}
                                                                                                                        {:kind :str :value ")"}]}]}
                                                                                                {:kind :if
                                                                                                 :children [{:kind :op :op "=="
                                                                                                             :children [{:kind :var :name "kind"}
                                                                                                                        {:kind :str :value "var"}]}
                                                                                                            {:kind :field :name "name"
                                                                                                             :children [{:kind :var :name "node"}]}
                                                                                                            {:kind :if
                                                                                                             :children [{:kind :op :op "=="
                                                                                                                         :children [{:kind :var :name "kind"}
                                                                                                                                    {:kind :str :value "call"}]}
                                                                                                                        {:kind :call
                                                                                                                         :children [{:kind :var :name "cat"}
                                                                                                                                    {:kind :list
                                                                                                                                     :children [{:kind :str :value "("}
                                                                                                                                                {:kind :call
                                                                                                                                                 :children [{:kind :var :name "spaced"}
                                                                                                                                                            {:kind :var :name "node"}]}
                                                                                                                                                {:kind :str :value ")"}]}]}
                                                                                                                        {:kind :if
                                                                                                                         :children [{:kind :op :op "=="
                                                                                                                                     :children [{:kind :var :name "kind"}
                                                                                                                                                {:kind :str :value "let"}]}
                                                                                                                                    {:kind :call
                                                                                                                                     :children [{:kind :var :name "show-let"}
                                                                                                                                                {:kind :var :name "node"}]}
                                                                                                                                    {:kind :if
                                                                                                                                     :children [{:kind :op :op "=="
                                                                                                                                                 :children [{:kind :var :name "kind"}
                                                                                                                                                            {:kind :str :value "str"}]}
                                                                                                                                                {:kind :strop :op "string->fennel"
                                                                                                                                                 :children [{:kind :field :name "value"
                                                                                                                                                             :children [{:kind :var :name "node"}]}]}
                                                                                                                                                {:kind :if
                                                                                                                                                 :children [{:kind :op :op "=="
                                                                                                                                                             :children [{:kind :var :name "kind"}
                                                                                                                                                                        {:kind :str :value "strop"}]}
                                                                                                                                                            {:kind :call
                                                                                                                                                             :children [{:kind :var :name "cat"}
                                                                                                                                                                        {:kind :list
                                                                                                                                                                         :children [{:kind :str :value "("}
                                                                                                                                                                                    {:kind :field :name "op"
                                                                                                                                                                                     :children [{:kind :var :name "node"}]}
                                                                                                                                                                                    {:kind :str :value " "}
                                                                                                                                                                                    {:kind :call
                                                                                                                                                                                     :children [{:kind :var :name "spaced"}
                                                                                                                                                                                                {:kind :var :name "node"}]}
                                                                                                                                                                                    {:kind :str :value ")"}]}]}
                                                                                                                                                            {:kind :if
                                                                                                                                                             :children [{:kind :op :op "=="
                                                                                                                                                                         :children [{:kind :var :name "kind"}
                                                                                                                                                                                    {:kind :str :value "list"}]}
                                                                                                                                                                        {:kind :call
                                                                                                                                                                         :children [{:kind :var :name "cat"}
                                                                                                                                                                                    {:kind :list
                                                                                                                                                                                     :children [{:kind :str :value "["}
                                                                                                                                                                                                {:kind :call
                                                                                                                                                                                                 :children [{:kind :var :name "spaced"}
                                                                                                                                                                                                            {:kind :var :name "node"}]}
                                                                                                                                                                                                {:kind :str :value "]"}]}]}
                                                                                                                                                                        {:kind :if
                                                                                                                                                                         :children [{:kind :op :op "=="
                                                                                                                                                                                     :children [{:kind :var :name "kind"}
                                                                                                                                                                                                {:kind :str :value "index"}]}
                                                                                                                                                                                    {:kind :call
                                                                                                                                                                                     :children [{:kind :var :name "cat"}
                                                                                                                                                                                                {:kind :list
                                                                                                                                                                                                 :children [{:kind :str :value "(. "}
                                                                                                                                                                                                            {:kind :call
                                                                                                                                                                                                             :children [{:kind :var :name "spaced"}
                                                                                                                                                                                                                        {:kind :var :name "node"}]}
                                                                                                                                                                                                            {:kind :str :value ")"}]}]}
                                                                                                                                                                                    {:kind :if
                                                                                                                                                                                     :children [{:kind :op :op "=="
                                                                                                                                                                                                 :children [{:kind :var :name "kind"}
                                                                                                                                                                                                            {:kind :str :value "length"}]}
                                                                                                                                                                                                {:kind :call
                                                                                                                                                                                                 :children [{:kind :var :name "cat"}
                                                                                                                                                                                                            {:kind :list
                                                                                                                                                                                                             :children [{:kind :str :value "(# "}
                                                                                                                                                                                                                        {:kind :call
                                                                                                                                                                                                                         :children [{:kind :var :name "show-child"}
                                                                                                                                                                                                                                    {:kind :var :name "node"}
                                                                                                                                                                                                                                    {:kind :int :value 1}]}
                                                                                                                                                                                                                        {:kind :str :value ")"}]}]}
                                                                                                                                                                                                {:kind :if
                                                                                                                                                                                                 :children [{:kind :op :op "=="
                                                                                                                                                                                                             :children [{:kind :var :name "kind"}
                                                                                                                                                                                                                        {:kind :str :value "concat"}]}
                                                                                                                                                                                                            {:kind :call
                                                                                                                                                                                                             :children [{:kind :var :name "cat"}
                                                                                                                                                                                                                        {:kind :list
                                                                                                                                                                                                                         :children [{:kind :str :value "(++ "}
                                                                                                                                                                                                                                    {:kind :call
                                                                                                                                                                                                                                     :children [{:kind :var :name "spaced"}
                                                                                                                                                                                                                                                {:kind :var :name "node"}]}
                                                                                                                                                                                                                                    {:kind :str :value ")"}]}]}
                                                                                                                                                                                                            {:kind :if
                                                                                                                                                                                                             :children [{:kind :op :op "=="
                                                                                                                                                                                                                         :children [{:kind :var :name "kind"}
                                                                                                                                                                                                                                    {:kind :str :value "field"}]}
                                                                                                                                                                                                                        {:kind :call
                                                                                                                                                                                                                         :children [{:kind :var :name "cat"}
                                                                                                                                                                                                                                    {:kind :list
                                                                                                                                                                                                                                     :children [{:kind :str :value "(. "}
                                                                                                                                                                                                                                                {:kind :call
                                                                                                                                                                                                                                                 :children [{:kind :var :name "show-child"}
                                                                                                                                                                                                                                                            {:kind :var :name "node"}
                                                                                                                                                                                                                                                            {:kind :int :value 1}]}
                                                                                                                                                                                                                                                {:kind :str :value " :"}
                                                                                                                                                                                                                                                {:kind :field :name "name"
                                                                                                                                                                                                                                                 :children [{:kind :var :name "node"}]}
                                                                                                                                                                                                                                                {:kind :str :value ")"}]}]}
                                                                                                                                                                                                                        {:kind :call
                                                                                                                                                                                                                         :children [{:kind :var :name "cat"}
                                                                                                                                                                                                                                    {:kind :list
                                                                                                                                                                                                                                     :children [{:kind :str :value "(unknown-node-kind "}
                                                                                                                                                                                                                                                {:kind :strop :op "string->fennel"
                                                                                                                                                                                                                                                 :children [{:kind :var :name "kind"}]}
                                                                                                                                                                                                                                                {:kind :str :value ")"}]}]}]}]}]}]}]}]}]}]}]}]}]}]}]}]}]}]}]}
            {:kind :var :name "show-node"}]}
