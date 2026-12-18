{:kind :let :names ["range-map" "map" "join-from" "join" "cat" "member" "fennel-name" "fennel-op" "unknown" "compile-child" "spaced" "spaced-from" "compile-let" "compile-strop" "compile-fennel-fn" "compile-fennel-let" "compile-table" "compile-node"] :children [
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
; fennel-name
{:kind :fn :params ["name"] :children [
{:kind :strop :op ".." :children [
{:kind :str :value "al-"}
{:kind :var :name "name"}
]}
]}
; fennel-op
{:kind :fn :params ["op"] :children [
{:kind :if :children [
{:kind :op :op "==" :children [
{:kind :var :name "op"}
{:kind :str :value "/"}
]}
{:kind :str :value "//"}
{:kind :if :children [
{:kind :op :op "==" :children [
{:kind :var :name "op"}
{:kind :str :value "=="}
]}
{:kind :str :value "="}
{:kind :if :children [
{:kind :op :op "==" :children [
{:kind :var :name "op"}
{:kind :str :value "!="}
]}
{:kind :str :value "not="}
{:kind :var :name "op"}
]}
]}
]}
]}
; unknown
{:kind :fn :params ["what"] :children [
{:kind :call :children [
{:kind :var :name "cat"}
{:kind :list :children [
{:kind :str :value "(unknown-node-kind "}
{:kind :strop :op "string->fennel" :children [
{:kind :var :name "what"}
]}
{:kind :str :value ")"}
]}
]}
]}
; compile-child
{:kind :fn :params ["node" "i"] :children [
{:kind :call :children [
{:kind :var :name "compile-node"}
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
{:kind :var :name "compile-node"}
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
{:kind :var :name "compile-child"}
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
; compile-let
{:kind :fn :params ["node"] :children [
{:kind :let :names ["names" "n" "vars" "sets" "body"] :children [
; names
{:kind :field :name "names" :children [
{:kind :var :name "node"}
]}
; n
{:kind :length :children [
{:kind :var :name "names"}
]}
; vars
{:kind :call :children [
{:kind :var :name "range-map"}
{:kind :fn :params ["i"] :children [
{:kind :call :children [
{:kind :var :name "cat"}
{:kind :list :children [
{:kind :str :value "(var "}
{:kind :call :children [
{:kind :var :name "fennel-name"}
{:kind :index :children [
{:kind :var :name "names"}
{:kind :var :name "i"}
]}
]}
{:kind :str :value " nil)"}
]}
]}
]}
{:kind :int :value 1}
{:kind :var :name "n"}
]}
; sets
{:kind :call :children [
{:kind :var :name "range-map"}
{:kind :fn :params ["i"] :children [
{:kind :call :children [
{:kind :var :name "cat"}
{:kind :list :children [
{:kind :str :value "(set "}
{:kind :call :children [
{:kind :var :name "fennel-name"}
{:kind :index :children [
{:kind :var :name "names"}
{:kind :var :name "i"}
]}
]}
{:kind :str :value " "}
{:kind :call :children [
{:kind :var :name "compile-child"}
{:kind :var :name "node"}
{:kind :var :name "i"}
]}
{:kind :str :value ")"}
]}
]}
]}
{:kind :int :value 1}
{:kind :var :name "n"}
]}
; body
{:kind :call :children [
{:kind :var :name "compile-child"}
{:kind :var :name "node"}
{:kind :op :op "+" :children [
{:kind :var :name "n"}
{:kind :int :value 1}
]}
]}
; in
{:kind :call :children [
{:kind :var :name "cat"}
{:kind :list :children [
{:kind :str :value "("}
{:kind :call :children [
{:kind :var :name "join"}
{:kind :concat :children [
{:kind :list :children [
{:kind :str :value "do"}
]}
{:kind :concat :children [
{:kind :var :name "vars"}
{:kind :concat :children [
{:kind :var :name "sets"}
{:kind :list :children [
{:kind :var :name "body"}
]}
]}
]}
]}
{:kind :str :value " "}
]}
{:kind :str :value ")"}
]}
]}
]}
]}
; compile-strop
{:kind :fn :params ["node"] :children [
{:kind :let :names ["op"] :children [
; op
{:kind :field :name "op" :children [
{:kind :var :name "node"}
]}
; in
{:kind :if :children [
{:kind :op :op "==" :children [
{:kind :var :name "op"}
{:kind :str :value ".."}
]}
{:kind :call :children [
{:kind :var :name "cat"}
{:kind :list :children [
{:kind :str :value "(.. "}
{:kind :call :children [
{:kind :var :name "spaced"}
{:kind :var :name "node"}
]}
{:kind :str :value ")"}
]}
]}
{:kind :if :children [
{:kind :op :op "==" :children [
{:kind :var :name "op"}
{:kind :str :value "int->string"}
]}
{:kind :call :children [
{:kind :var :name "cat"}
{:kind :list :children [
{:kind :str :value "(tostring "}
{:kind :call :children [
{:kind :var :name "compile-child"}
{:kind :var :name "node"}
{:kind :int :value 1}
]}
{:kind :str :value ")"}
]}
]}
{:kind :if :children [
{:kind :op :op "==" :children [
{:kind :var :name "op"}
{:kind :str :value "string->fennel"}
]}
{:kind :call :children [
{:kind :var :name "cat"}
{:kind :list :children [
{:kind :str :value "((fn [s] (let [r (s:gsub \"[%c\\\"\\\\]\" (fn [c] (case c \"\\\"\" \"\\\\\\\"\" \"\\\\\" \"\\\\\\\\\" \"\\n\" \"\\\\n\" _ (string.format \"\\\\%03d\" (c:byte)))))] (.. \"\\\"\" r \"\\\"\"))) "}
{:kind :call :children [
{:kind :var :name "compile-child"}
{:kind :var :name "node"}
{:kind :int :value 1}
]}
{:kind :str :value ")"}
]}
]}
{:kind :call :children [
{:kind :var :name "unknown"}
{:kind :strop :op ".." :children [
{:kind :str :value "strop "}
{:kind :var :name "op"}
]}
]}
]}
]}
]}
]}
]}
; compile-fennel-fn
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
; compile-fennel-let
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
{:kind :var :name "compile-child"}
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
; compile-table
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
{:kind :var :name "compile-child"}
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
; compile-node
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
{:kind :var :name "compile-fennel-fn"}
{:kind :var :name "node"}
]}
{:kind :op :op "==" :children [
{:kind :var :name "kind"}
{:kind :str :value "fennel-let"}
]}
{:kind :call :children [
{:kind :var :name "compile-fennel-let"}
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
{:kind :var :name "compile-child"}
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
{:kind :var :name "compile-child"}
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
{:kind :var :name "compile-child"}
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
{:kind :var :name "compile-child"}
{:kind :var :name "node"}
{:kind :int :value 1}
]}
{:kind :str :value " "}
{:kind :call :children [
{:kind :var :name "compile-child"}
{:kind :var :name "node"}
{:kind :int :value 2}
]}
{:kind :str :value " "}
{:kind :call :children [
{:kind :var :name "compile-child"}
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
{:kind :var :name "compile-table"}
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
{:kind :call :children [
{:kind :var :name "fennel-op"}
{:kind :field :name "op" :children [
{:kind :var :name "node"}
]}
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
{:kind :call :children [
{:kind :var :name "map"}
{:kind :var :name "fennel-name"}
{:kind :field :name "params" :children [
{:kind :var :name "node"}
]}
]}
{:kind :str :value " "}
]}
{:kind :str :value "] "}
{:kind :call :children [
{:kind :var :name "compile-child"}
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
{:kind :call :children [
{:kind :var :name "fennel-name"}
{:kind :field :name "name" :children [
{:kind :var :name "node"}
]}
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
{:kind :var :name "compile-let"}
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
{:kind :var :name "compile-strop"}
{:kind :var :name "node"}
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
{:kind :str :value "(length "}
{:kind :call :children [
{:kind :var :name "compile-child"}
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
{:kind :str :value "(let [r []] (each [_ v (ipairs "}
{:kind :call :children [
{:kind :var :name "compile-child"}
{:kind :var :name "node"}
{:kind :int :value 1}
]}
{:kind :str :value ")] (table.insert r v)) (each [_ v (ipairs "}
{:kind :call :children [
{:kind :var :name "compile-child"}
{:kind :var :name "node"}
{:kind :int :value 2}
]}
{:kind :str :value ")] (table.insert r v)) r)"}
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
{:kind :var :name "compile-child"}
{:kind :var :name "node"}
{:kind :int :value 1}
]}
{:kind :str :value " "}
{:kind :strop :op "string->fennel" :children [
{:kind :field :name "name" :children [
{:kind :var :name "node"}
]}
]}
{:kind :str :value ")"}
]}
]}
{:kind :call :children [
{:kind :var :name "unknown"}
{:kind :var :name "kind"}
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
{:kind :var :name "compile-node"}
]}
