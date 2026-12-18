{:kind :let :names ["range-map" "map" "join-from" "join" "cat" "member" "show-child" "spaced" "spaced-from" "show-let" "show-fennel-fn" "show-fennel-let" "show-table" "show-node"] :children [
; range-map
{:kind :fn :params ["f" "i" "n"] :children [
{:kind :if :children [
{:kind :op :op ">" :children [
{:kind :var :name "i"}
{:kind :var :name "n"}
]}
{:kind :list :children []}
{:kind :concat :children [
{:kind :list :children [
{:kind :call :children [
{:kind :var :name "f"}
{:kind :var :name "i"}
]}
]}
{:kind :call :children [
{:kind :var :name "range-map"}
{:kind :var :name "f"}
{:kind :op :op "+" :children [
{:kind :var :name "i"}
{:kind :int :value 1}
]}
{:kind :var :name "n"}
]}
]}
]}
]}
; map
{:kind :fn :params ["f" "xs"] :children [
{:kind :call :children [
{:kind :var :name "range-map"}
{:kind :fn :params ["i"] :children [
{:kind :call :children [
{:kind :var :name "f"}
{:kind :index :children [
{:kind :var :name "xs"}
{:kind :var :name "i"}
]}
]}
]}
{:kind :int :value 1}
{:kind :length :children [
{:kind :var :name "xs"}
]}
]}
]}
; join-from
{:kind :fn :params ["xs" "sep" "i"] :children [
{:kind :if :children [
{:kind :op :op "==" :children [
{:kind :var :name "i"}
{:kind :length :children [
{:kind :var :name "xs"}
]}
]}
{:kind :index :children [
{:kind :var :name "xs"}
{:kind :var :name "i"}
]}
{:kind :strop :op ".." :children [
{:kind :index :children [
{:kind :var :name "xs"}
{:kind :var :name "i"}
]}
{:kind :strop :op ".." :children [
{:kind :var :name "sep"}
{:kind :call :children [
{:kind :var :name "join-from"}
{:kind :var :name "xs"}
{:kind :var :name "sep"}
{:kind :op :op "+" :children [
{:kind :var :name "i"}
{:kind :int :value 1}
]}
]}
]}
]}
]}
]}
; join
{:kind :fn :params ["xs" "sep"] :children [
{:kind :if :children [
{:kind :op :op "==" :children [
{:kind :length :children [
{:kind :var :name "xs"}
]}
{:kind :int :value 0}
]}
{:kind :str :value ""}
{:kind :call :children [
{:kind :var :name "join-from"}
{:kind :var :name "xs"}
{:kind :var :name "sep"}
{:kind :int :value 1}
]}
]}
]}
; cat
{:kind :fn :params ["parts"] :children [
{:kind :call :children [
{:kind :var :name "join"}
{:kind :var :name "parts"}
{:kind :str :value ""}
]}
]}
; member
{:kind :fn :params ["x" "xs" "i"] :children [
{:kind :if :children [
{:kind :op :op ">" :children [
{:kind :var :name "i"}
{:kind :length :children [
{:kind :var :name "xs"}
]}
]}
{:kind :bool :value false}
{:kind :op :op "==" :children [
{:kind :var :name "x"}
{:kind :index :children [
{:kind :var :name "xs"}
{:kind :var :name "i"}
]}
]}
{:kind :bool :value true}
{:kind :call :children [
{:kind :var :name "member"}
{:kind :var :name "x"}
{:kind :var :name "xs"}
{:kind :op :op "+" :children [
{:kind :var :name "i"}
{:kind :int :value 1}
]}
]}
]}
]}
; show-child
{:kind :fn :params ["node" "i"] :children [
{:kind :call :children [
{:kind :var :name "show-node"}
{:kind :index :children [
{:kind :field :name "children" :children [
{:kind :var :name "node"}
]}
{:kind :var :name "i"}
]}
]}
]}
; spaced
{:kind :fn :params ["node"] :children [
{:kind :call :children [
{:kind :var :name "join"}
{:kind :call :children [
{:kind :var :name "map"}
{:kind :var :name "show-node"}
{:kind :field :name "children" :children [
{:kind :var :name "node"}
]}
]}
{:kind :str :value " "}
]}
]}
; spaced-from
{:kind :fn :params ["node" "i"] :children [
{:kind :call :children [
{:kind :var :name "join"}
{:kind :call :children [
{:kind :var :name "range-map"}
{:kind :fn :params ["j"] :children [
{:kind :call :children [
{:kind :var :name "show-child"}
{:kind :var :name "node"}
{:kind :var :name "j"}
]}
]}
{:kind :var :name "i"}
{:kind :length :children [
{:kind :field :name "children" :children [
{:kind :var :name "node"}
]}
]}
]}
{:kind :str :value " "}
]}
]}
; show-let
{:kind :fn :params ["node"] :children [
{:kind :let :names ["names" "n" "pairs"] :children [
; names
{:kind :field :name "names" :children [
{:kind :var :name "node"}
]}
; n
{:kind :length :children [
{:kind :var :name "names"}
]}
; pairs
{:kind :call :children [
{:kind :var :name "range-map"}
{:kind :fn :params ["i"] :children [
{:kind :call :children [
{:kind :var :name "cat"}
{:kind :list :children [
{:kind :index :children [
{:kind :var :name "names"}
{:kind :var :name "i"}
]}
{:kind :str :value " "}
{:kind :call :children [
{:kind :var :name "show-child"}
{:kind :var :name "node"}
{:kind :var :name "i"}
]}
]}
]}
]}
{:kind :int :value 1}
{:kind :var :name "n"}
]}
; in
{:kind :call :children [
{:kind :var :name "cat"}
{:kind :list :children [
{:kind :str :value "(let ["}
{:kind :call :children [
{:kind :var :name "join"}
{:kind :var :name "pairs"}
{:kind :str :value " "}
]}
{:kind :str :value "] "}
{:kind :call :children [
{:kind :var :name "show-child"}
{:kind :var :name "node"}
{:kind :op :op "+" :children [
{:kind :var :name "n"}
{:kind :int :value 1}
]}
]}
{:kind :str :value ")"}
]}
]}
]}
]}
; show-fennel-fn
{:kind :fn :params ["node"] :children [
{:kind :let :names ["name"] :children [
; name
{:kind :field :name "name" :children [
{:kind :var :name "node"}
]}
; in
{:kind :call :children [
{:kind :var :name "cat"}
{:kind :list :children [
{:kind :str :value "(fn "}
{:kind :if :children [
{:kind :var :name "name"}
{:kind :strop :op ".." :children [
{:kind :var :name "name"}
{:kind :str :value " "}
]}
{:kind :str :value ""}
]}
{:kind :str :value "["}
{:kind :call :children [
{:kind :var :name "join"}
{:kind :field :name "params" :children [
{:kind :var :name "node"}
]}
{:kind :str :value " "}
]}
{:kind :str :value "] "}
{:kind :call :children [
{:kind :var :name "spaced"}
{:kind :var :name "node"}
]}
{:kind :str :value ")"}
]}
]}
]}
]}
; show-fennel-let
{:kind :fn :params ["node"] :children [
{:kind :let :names ["names" "n" "bindings"] :children [
; names
{:kind :field :name "names" :children [
{:kind :var :name "node"}
]}
; n
{:kind :length :children [
{:kind :var :name "names"}
]}
; bindings
{:kind :call :children [
{:kind :var :name "range-map"}
{:kind :fn :params ["i"] :children [
{:kind :call :children [
{:kind :var :name "cat"}
{:kind :list :children [
{:kind :index :children [
{:kind :var :name "names"}
{:kind :var :name "i"}
]}
{:kind :str :value " "}
{:kind :call :children [
{:kind :var :name "show-child"}
{:kind :var :name "node"}
{:kind :var :name "i"}
]}
]}
]}
]}
{:kind :int :value 1}
{:kind :var :name "n"}
]}
; in
{:kind :call :children [
{:kind :var :name "cat"}
{:kind :list :children [
{:kind :str :value "(let ["}
{:kind :call :children [
{:kind :var :name "join"}
{:kind :var :name "bindings"}
{:kind :str :value " "}
]}
{:kind :str :value "] "}
{:kind :call :children [
{:kind :var :name "spaced-from"}
{:kind :var :name "node"}
{:kind :op :op "+" :children [
{:kind :var :name "n"}
{:kind :int :value 1}
]}
]}
{:kind :str :value ")"}
]}
]}
]}
]}
; show-table
{:kind :fn :params ["node"] :children [
{:kind :let :names ["keys"] :children [
; keys
{:kind :field :name "keys" :children [
{:kind :var :name "node"}
]}
; in
{:kind :call :children [
{:kind :var :name "cat"}
{:kind :list :children [
{:kind :str :value "{"}
{:kind :call :children [
{:kind :var :name "join"}
{:kind :call :children [
{:kind :var :name "range-map"}
{:kind :fn :params ["i"] :children [
{:kind :call :children [
{:kind :var :name "cat"}
{:kind :list :children [
{:kind :strop :op "string->fennel" :children [
{:kind :index :children [
{:kind :var :name "keys"}
{:kind :var :name "i"}
]}
]}
{:kind :str :value " "}
{:kind :call :children [
{:kind :var :name "show-child"}
{:kind :var :name "node"}
{:kind :var :name "i"}
]}
]}
]}
]}
{:kind :int :value 1}
{:kind :length :children [
{:kind :var :name "keys"}
]}
]}
{:kind :str :value " "}
]}
{:kind :str :value "}"}
]}
]}
]}
]}
; show-node
{:kind :fn :params ["node"] :children [
{:kind :let :names ["kind"] :children [
; kind
{:kind :field :name "kind" :children [
{:kind :var :name "node"}
]}
; in
{:kind :if :children [
{:kind :op :op "==" :children [
{:kind :var :name "kind"}
{:kind :str :value "nil"}
]}
{:kind :str :value "nil"}
{:kind :op :op "==" :children [
{:kind :var :name "kind"}
{:kind :str :value "sym"}
]}
{:kind :field :name "name" :children [
{:kind :var :name "node"}
]}
{:kind :op :op "==" :children [
{:kind :var :name "kind"}
{:kind :str :value "fennel-fn"}
]}
{:kind :call :children [
{:kind :var :name "show-fennel-fn"}
{:kind :var :name "node"}
]}
{:kind :op :op "==" :children [
{:kind :var :name "kind"}
{:kind :str :value "fennel-let"}
]}
{:kind :call :children [
{:kind :var :name "show-fennel-let"}
{:kind :var :name "node"}
]}
{:kind :op :op "==" :children [
{:kind :var :name "kind"}
{:kind :str :value "local"}
]}
{:kind :call :children [
{:kind :var :name "cat"}
{:kind :list :children [
{:kind :str :value "(local "}
{:kind :field :name "name" :children [
{:kind :var :name "node"}
]}
{:kind :str :value " "}
{:kind :call :children [
{:kind :var :name "show-child"}
{:kind :var :name "node"}
{:kind :int :value 1}
]}
{:kind :str :value ")"}
]}
]}
{:kind :op :op "==" :children [
{:kind :var :name "kind"}
{:kind :str :value "fennel-var"}
]}
{:kind :call :children [
{:kind :var :name "cat"}
{:kind :list :children [
{:kind :str :value "(var "}
{:kind :field :name "name" :children [
{:kind :var :name "node"}
]}
{:kind :str :value " "}
{:kind :call :children [
{:kind :var :name "show-child"}
{:kind :var :name "node"}
{:kind :int :value 1}
]}
{:kind :str :value ")"}
]}
]}
{:kind :op :op "==" :children [
{:kind :var :name "kind"}
{:kind :str :value "each"}
]}
{:kind :call :children [
{:kind :var :name "cat"}
{:kind :list :children [
{:kind :str :value "(each ["}
{:kind :call :children [
{:kind :var :name "join"}
{:kind :field :name "names" :children [
{:kind :var :name "node"}
]}
{:kind :str :value " "}
]}
{:kind :str :value " "}
{:kind :call :children [
{:kind :var :name "show-child"}
{:kind :var :name "node"}
{:kind :int :value 1}
]}
{:kind :str :value "] "}
{:kind :call :children [
{:kind :var :name "spaced-from"}
{:kind :var :name "node"}
{:kind :int :value 2}
]}
{:kind :str :value ")"}
]}
]}
{:kind :op :op "==" :children [
{:kind :var :name "kind"}
{:kind :str :value "for"}
]}
{:kind :call :children [
{:kind :var :name "cat"}
{:kind :list :children [
{:kind :str :value "(for ["}
{:kind :field :name "name" :children [
{:kind :var :name "node"}
]}
{:kind :str :value " "}
{:kind :call :children [
{:kind :var :name "show-child"}
{:kind :var :name "node"}
{:kind :int :value 1}
]}
{:kind :str :value " "}
{:kind :call :children [
{:kind :var :name "show-child"}
{:kind :var :name "node"}
{:kind :int :value 2}
]}
{:kind :str :value " "}
{:kind :call :children [
{:kind :var :name "show-child"}
{:kind :var :name "node"}
{:kind :int :value 3}
]}
{:kind :str :value "] "}
{:kind :call :children [
{:kind :var :name "spaced-from"}
{:kind :var :name "node"}
{:kind :int :value 4}
]}
{:kind :str :value ")"}
]}
]}
{:kind :op :op "==" :children [
{:kind :var :name "kind"}
{:kind :str :value "table"}
]}
{:kind :call :children [
{:kind :var :name "show-table"}
{:kind :var :name "node"}
]}
{:kind :call :children [
{:kind :var :name "member"}
{:kind :var :name "kind"}
{:kind :list :children [
{:kind :str :value "do"}
{:kind :str :value "set"}
{:kind :str :value "."}
{:kind :str :value "+"}
{:kind :str :value "-"}
{:kind :str :value "*"}
{:kind :str :value "/"}
{:kind :str :value "//"}
{:kind :str :value "%"}
{:kind :str :value ".."}
{:kind :str :value "="}
{:kind :str :value "not="}
{:kind :str :value "<"}
{:kind :str :value ">"}
{:kind :str :value "<="}
{:kind :str :value ">="}
{:kind :str :value "and"}
{:kind :str :value "or"}
{:kind :str :value "not"}
]}
{:kind :int :value 1}
]}
{:kind :call :children [
{:kind :var :name "cat"}
{:kind :list :children [
{:kind :str :value "("}
{:kind :var :name "kind"}
{:kind :str :value " "}
{:kind :call :children [
{:kind :var :name "spaced"}
{:kind :var :name "node"}
]}
{:kind :str :value ")"}
]}
]}
{:kind :if :children [
{:kind :op :op "==" :children [
{:kind :var :name "kind"}
{:kind :str :value "int"}
]}
{:kind :if :children [
{:kind :op :op "==" :children [
{:kind :field :name "value" :children [
{:kind :var :name "node"}
]}
{:kind :int :value (- -9223372036854775807 1)}
]}
{:kind :str :value "(- -9223372036854775807 1)"}
{:kind :strop :op "int->string" :children [
{:kind :field :name "value" :children [
{:kind :var :name "node"}
]}
]}
]}
{:kind :if :children [
{:kind :op :op "==" :children [
{:kind :var :name "kind"}
{:kind :str :value "bool"}
]}
{:kind :if :children [
{:kind :field :name "value" :children [
{:kind :var :name "node"}
]}
{:kind :str :value "true"}
{:kind :str :value "false"}
]}
{:kind :if :children [
{:kind :op :op "==" :children [
{:kind :var :name "kind"}
{:kind :str :value "op"}
]}
{:kind :call :children [
{:kind :var :name "cat"}
{:kind :list :children [
{:kind :str :value "("}
{:kind :field :name "op" :children [
{:kind :var :name "node"}
]}
{:kind :str :value " "}
{:kind :call :children [
{:kind :var :name "spaced"}
{:kind :var :name "node"}
]}
{:kind :str :value ")"}
]}
]}
{:kind :if :children [
{:kind :op :op "==" :children [
{:kind :var :name "kind"}
{:kind :str :value "if"}
]}
{:kind :call :children [
{:kind :var :name "cat"}
{:kind :list :children [
{:kind :str :value "(if "}
{:kind :call :children [
{:kind :var :name "spaced"}
{:kind :var :name "node"}
]}
{:kind :str :value ")"}
]}
]}
{:kind :if :children [
{:kind :op :op "==" :children [
{:kind :var :name "kind"}
{:kind :str :value "fn"}
]}
{:kind :call :children [
{:kind :var :name "cat"}
{:kind :list :children [
{:kind :str :value "(fn ["}
{:kind :call :children [
{:kind :var :name "join"}
{:kind :field :name "params" :children [
{:kind :var :name "node"}
]}
{:kind :str :value " "}
]}
{:kind :str :value "] "}
{:kind :call :children [
{:kind :var :name "show-child"}
{:kind :var :name "node"}
{:kind :int :value 1}
]}
{:kind :str :value ")"}
]}
]}
{:kind :if :children [
{:kind :op :op "==" :children [
{:kind :var :name "kind"}
{:kind :str :value "var"}
]}
{:kind :field :name "name" :children [
{:kind :var :name "node"}
]}
{:kind :if :children [
{:kind :op :op "==" :children [
{:kind :var :name "kind"}
{:kind :str :value "call"}
]}
{:kind :call :children [
{:kind :var :name "cat"}
{:kind :list :children [
{:kind :str :value "("}
{:kind :call :children [
{:kind :var :name "spaced"}
{:kind :var :name "node"}
]}
{:kind :str :value ")"}
]}
]}
{:kind :if :children [
{:kind :op :op "==" :children [
{:kind :var :name "kind"}
{:kind :str :value "let"}
]}
{:kind :call :children [
{:kind :var :name "show-let"}
{:kind :var :name "node"}
]}
{:kind :if :children [
{:kind :op :op "==" :children [
{:kind :var :name "kind"}
{:kind :str :value "str"}
]}
{:kind :strop :op "string->fennel" :children [
{:kind :field :name "value" :children [
{:kind :var :name "node"}
]}
]}
{:kind :if :children [
{:kind :op :op "==" :children [
{:kind :var :name "kind"}
{:kind :str :value "strop"}
]}
{:kind :call :children [
{:kind :var :name "cat"}
{:kind :list :children [
{:kind :str :value "("}
{:kind :field :name "op" :children [
{:kind :var :name "node"}
]}
{:kind :str :value " "}
{:kind :call :children [
{:kind :var :name "spaced"}
{:kind :var :name "node"}
]}
{:kind :str :value ")"}
]}
]}
{:kind :if :children [
{:kind :op :op "==" :children [
{:kind :var :name "kind"}
{:kind :str :value "list"}
]}
{:kind :call :children [
{:kind :var :name "cat"}
{:kind :list :children [
{:kind :str :value "["}
{:kind :call :children [
{:kind :var :name "spaced"}
{:kind :var :name "node"}
]}
{:kind :str :value "]"}
]}
]}
{:kind :if :children [
{:kind :op :op "==" :children [
{:kind :var :name "kind"}
{:kind :str :value "index"}
]}
{:kind :call :children [
{:kind :var :name "cat"}
{:kind :list :children [
{:kind :str :value "(. "}
{:kind :call :children [
{:kind :var :name "spaced"}
{:kind :var :name "node"}
]}
{:kind :str :value ")"}
]}
]}
{:kind :if :children [
{:kind :op :op "==" :children [
{:kind :var :name "kind"}
{:kind :str :value "length"}
]}
{:kind :call :children [
{:kind :var :name "cat"}
{:kind :list :children [
{:kind :str :value "(# "}
{:kind :call :children [
{:kind :var :name "show-child"}
{:kind :var :name "node"}
{:kind :int :value 1}
]}
{:kind :str :value ")"}
]}
]}
{:kind :if :children [
{:kind :op :op "==" :children [
{:kind :var :name "kind"}
{:kind :str :value "concat"}
]}
{:kind :call :children [
{:kind :var :name "cat"}
{:kind :list :children [
{:kind :str :value "(++ "}
{:kind :call :children [
{:kind :var :name "spaced"}
{:kind :var :name "node"}
]}
{:kind :str :value ")"}
]}
]}
{:kind :if :children [
{:kind :op :op "==" :children [
{:kind :var :name "kind"}
{:kind :str :value "field"}
]}
{:kind :call :children [
{:kind :var :name "cat"}
{:kind :list :children [
{:kind :str :value "(. "}
{:kind :call :children [
{:kind :var :name "show-child"}
{:kind :var :name "node"}
{:kind :int :value 1}
]}
{:kind :str :value " :"}
{:kind :field :name "name" :children [
{:kind :var :name "node"}
]}
{:kind :str :value ")"}
]}
]}
{:kind :call :children [
{:kind :var :name "cat"}
{:kind :list :children [
{:kind :str :value "(unknown-node-kind "}
{:kind :strop :op "string->fennel" :children [
{:kind :var :name "kind"}
]}
{:kind :str :value ")"}
]}
]}
]}
]}
]}
]}
]}
]}
]}
]}
]}
]}
]}
]}
]}
]}
]}
]}
]}
]}
; in
{:kind :var :name "show-node"}
]}
