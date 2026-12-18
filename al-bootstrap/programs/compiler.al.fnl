{:kind :do :children [
{:kind :fennel-fn :name "map" :params ["f" "xs"] :children [
{:kind :fennel-let :names ["ys"] :children [
; ys
{:kind :list :children []}
; in
{:kind :each :names ["_" "x"] :children [
{:kind :call :children [
{:kind :sym :name "ipairs"}
{:kind :sym :name "xs"}
]}
{:kind :call :children [
{:kind :sym :name "table.insert"}
{:kind :sym :name "ys"}
{:kind :call :children [
{:kind :sym :name "f"}
{:kind :sym :name "x"}
]}
]}
]}
{:kind :sym :name "ys"}
]}
]}
{:kind :fennel-fn :name "string->fennel" :params ["s"] :children [
{:kind :fennel-let :names ["escaped"] :children [
; escaped
{:kind :call :children [
{:kind :sym :name "string.gsub"}
{:kind :sym :name "s"}
{:kind :str :value "[%c\"\\]"}
{:kind :fennel-fn :params ["c"] :children [
{:kind :if :children [
{:kind "=" :children [
{:kind :sym :name "c"}
{:kind :str :value "\""}
]}
{:kind :str :value "\\\""}
{:kind "=" :children [
{:kind :sym :name "c"}
{:kind :str :value "\\"}
]}
{:kind :str :value "\\\\"}
{:kind "=" :children [
{:kind :sym :name "c"}
{:kind :str :value "\n"}
]}
{:kind :str :value "\\n"}
{:kind :call :children [
{:kind :sym :name "string.format"}
{:kind :str :value "\\%03d"}
{:kind :call :children [
{:kind :sym :name "string.byte"}
{:kind :sym :name "c"}
]}
]}
]}
]}
]}
; in
{:kind ".." :children [
{:kind :str :value "\""}
{:kind :sym :name "escaped"}
{:kind :str :value "\""}
]}
]}
]}
{:kind :local :name "plain-forms" :children [
{:kind :table :keys ["do" "set" "." "+" "-" "*" "/" "//" "%" ".." "=" "not=" "<" ">" "<=" ">=" "and" "or" "not"] :children [
; "do"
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
]}
]}
{:kind :fennel-fn :name "as-written" :params ["name"] :children [
{:kind :sym :name "name"}
]}
{:kind :fennel-fn :name "fennel-name" :params ["name"] :children [
{:kind ".." :children [
{:kind :str :value "al-"}
{:kind :sym :name "name"}
]}
]}
{:kind :fennel-fn :name "fennel-op" :params ["op"] :children [
{:kind :if :children [
{:kind "=" :children [
{:kind :sym :name "op"}
{:kind :str :value "/"}
]}
{:kind :str :value "//"}
{:kind "=" :children [
{:kind :sym :name "op"}
{:kind :str :value "=="}
]}
{:kind :str :value "="}
{:kind "=" :children [
{:kind :sym :name "op"}
{:kind :str :value "!="}
]}
{:kind :str :value "not="}
{:kind :sym :name "op"}
]}
]}
{:kind :fennel-fn :name "unknown" :params ["what"] :children [
{:kind ".." :children [
{:kind :str :value "(unknown-node-kind "}
{:kind :call :children [
{:kind :sym :name "string->fennel"}
{:kind :sym :name "what"}
]}
{:kind :str :value ")"}
]}
]}
{:kind :fennel-var :name "compile-node" :children [
{:kind :nil}
]}
{:kind :fennel-fn :name "compile-child" :params ["node" "i"] :children [
{:kind :call :children [
{:kind :sym :name "compile-node"}
{:kind "." :children [
{:kind :sym :name "node.children"}
{:kind :sym :name "i"}
]}
]}
]}
{:kind :fennel-fn :name "spaced" :params ["node"] :children [
{:kind :call :children [
{:kind :sym :name "table.concat"}
{:kind :call :children [
{:kind :sym :name "map"}
{:kind :sym :name "compile-node"}
{:kind :sym :name "node.children"}
]}
{:kind :str :value " "}
]}
]}
{:kind :fennel-fn :name "spaced-from" :params ["node" "i"] :children [
{:kind :fennel-let :names ["parts"] :children [
; parts
{:kind :list :children []}
; in
{:kind :for :name "j" :children [
{:kind :sym :name "i"}
{:kind :length :children [
{:kind :sym :name "node.children"}
]}
{:kind :int :value 1}
{:kind :call :children [
{:kind :sym :name "table.insert"}
{:kind :sym :name "parts"}
{:kind :call :children [
{:kind :sym :name "compile-child"}
{:kind :sym :name "node"}
{:kind :sym :name "j"}
]}
]}
]}
{:kind :call :children [
{:kind :sym :name "table.concat"}
{:kind :sym :name "parts"}
{:kind :str :value " "}
]}
]}
]}
{:kind :fennel-fn :name "bindings" :params ["node" "names" "spell"] :children [
{:kind :fennel-let :names ["parts"] :children [
; parts
{:kind :list :children []}
; in
{:kind :each :names ["i" "name"] :children [
{:kind :call :children [
{:kind :sym :name "ipairs"}
{:kind :sym :name "names"}
]}
{:kind :call :children [
{:kind :sym :name "table.insert"}
{:kind :sym :name "parts"}
{:kind ".." :children [
{:kind :call :children [
{:kind :sym :name "spell"}
{:kind :sym :name "name"}
]}
{:kind :str :value " "}
{:kind :call :children [
{:kind :sym :name "compile-child"}
{:kind :sym :name "node"}
{:kind :sym :name "i"}
]}
]}
]}
]}
{:kind :call :children [
{:kind :sym :name "table.concat"}
{:kind :sym :name "parts"}
{:kind :str :value " "}
]}
]}
]}
{:kind :fennel-fn :name "compile-fennel-fn" :params ["node"] :children [
{:kind ".." :children [
{:kind :str :value "(fn "}
{:kind :if :children [
{:kind :sym :name "node.name"}
{:kind ".." :children [
{:kind :sym :name "node.name"}
{:kind :str :value " "}
]}
{:kind :str :value ""}
]}
{:kind :str :value "["}
{:kind :call :children [
{:kind :sym :name "table.concat"}
{:kind :sym :name "node.params"}
{:kind :str :value " "}
]}
{:kind :str :value "] "}
{:kind :call :children [
{:kind :sym :name "spaced"}
{:kind :sym :name "node"}
]}
{:kind :str :value ")"}
]}
]}
{:kind :fennel-fn :name "compile-fennel-let" :params ["node"] :children [
{:kind ".." :children [
{:kind :str :value "(let ["}
{:kind :call :children [
{:kind :sym :name "bindings"}
{:kind :sym :name "node"}
{:kind :sym :name "node.names"}
{:kind :sym :name "as-written"}
]}
{:kind :str :value "] "}
{:kind :call :children [
{:kind :sym :name "spaced-from"}
{:kind :sym :name "node"}
{:kind "+" :children [
{:kind :length :children [
{:kind :sym :name "node.names"}
]}
{:kind :int :value 1}
]}
]}
{:kind :str :value ")"}
]}
]}
{:kind :fennel-fn :name "compile-table" :params ["node"] :children [
{:kind ".." :children [
{:kind :str :value "{"}
{:kind :call :children [
{:kind :sym :name "bindings"}
{:kind :sym :name "node"}
{:kind :sym :name "node.keys"}
{:kind :sym :name "string->fennel"}
]}
{:kind :str :value "}"}
]}
]}
{:kind :fennel-fn :name "compile-let" :params ["node"] :children [
{:kind :fennel-let :names ["parts"] :children [
; parts
{:kind :list :children [
{:kind :str :value "do"}
]}
; in
{:kind :each :names ["_" "name"] :children [
{:kind :call :children [
{:kind :sym :name "ipairs"}
{:kind :sym :name "node.names"}
]}
{:kind :call :children [
{:kind :sym :name "table.insert"}
{:kind :sym :name "parts"}
{:kind ".." :children [
{:kind :str :value "(var "}
{:kind :call :children [
{:kind :sym :name "fennel-name"}
{:kind :sym :name "name"}
]}
{:kind :str :value " nil)"}
]}
]}
]}
{:kind :each :names ["i" "name"] :children [
{:kind :call :children [
{:kind :sym :name "ipairs"}
{:kind :sym :name "node.names"}
]}
{:kind :call :children [
{:kind :sym :name "table.insert"}
{:kind :sym :name "parts"}
{:kind ".." :children [
{:kind :str :value "(set "}
{:kind :call :children [
{:kind :sym :name "fennel-name"}
{:kind :sym :name "name"}
]}
{:kind :str :value " "}
{:kind :call :children [
{:kind :sym :name "compile-child"}
{:kind :sym :name "node"}
{:kind :sym :name "i"}
]}
{:kind :str :value ")"}
]}
]}
]}
{:kind :call :children [
{:kind :sym :name "table.insert"}
{:kind :sym :name "parts"}
{:kind :call :children [
{:kind :sym :name "compile-child"}
{:kind :sym :name "node"}
{:kind "+" :children [
{:kind :length :children [
{:kind :sym :name "node.names"}
]}
{:kind :int :value 1}
]}
]}
]}
{:kind ".." :children [
{:kind :str :value "("}
{:kind :call :children [
{:kind :sym :name "table.concat"}
{:kind :sym :name "parts"}
{:kind :str :value " "}
]}
{:kind :str :value ")"}
]}
]}
]}
{:kind :fennel-fn :name "compile-strop" :params ["node"] :children [
{:kind :fennel-let :names ["op"] :children [
; op
{:kind :sym :name "node.op"}
; in
{:kind :if :children [
{:kind "=" :children [
{:kind :sym :name "op"}
{:kind :str :value ".."}
]}
{:kind ".." :children [
{:kind :str :value "(.. "}
{:kind :call :children [
{:kind :sym :name "spaced"}
{:kind :sym :name "node"}
]}
{:kind :str :value ")"}
]}
{:kind "=" :children [
{:kind :sym :name "op"}
{:kind :str :value "int->string"}
]}
{:kind ".." :children [
{:kind :str :value "(tostring "}
{:kind :call :children [
{:kind :sym :name "compile-child"}
{:kind :sym :name "node"}
{:kind :int :value 1}
]}
{:kind :str :value ")"}
]}
{:kind "=" :children [
{:kind :sym :name "op"}
{:kind :str :value "string->fennel"}
]}
{:kind ".." :children [
{:kind :str :value "((fn [s] (let [r (s:gsub \"[%c\\\"\\\\]\" (fn [c] (case c \"\\\"\" \"\\\\\\\"\" \"\\\\\" \"\\\\\\\\\" \"\\n\" \"\\\\n\" _ (string.format \"\\\\%03d\" (c:byte)))))] (.. \"\\\"\" r \"\\\"\"))) "}
{:kind :call :children [
{:kind :sym :name "compile-child"}
{:kind :sym :name "node"}
{:kind :int :value 1}
]}
{:kind :str :value ")"}
]}
{:kind :call :children [
{:kind :sym :name "unknown"}
{:kind ".." :children [
{:kind :str :value "strop "}
{:kind :sym :name "op"}
]}
]}
]}
]}
]}
{:kind :set :children [
{:kind :sym :name "compile-node"}
{:kind :fennel-fn :params ["node"] :children [
{:kind :fennel-let :names ["kind"] :children [
; kind
{:kind :sym :name "node.kind"}
; in
{:kind :if :children [
{:kind "=" :children [
{:kind :sym :name "kind"}
{:kind :str :value "int"}
]}
{:kind :if :children [
{:kind "=" :children [
{:kind :sym :name "node.value"}
{:kind :int :value (- -9223372036854775807 1)}
]}
{:kind :str :value "(- -9223372036854775807 1)"}
{:kind :call :children [
{:kind :sym :name "tostring"}
{:kind :sym :name "node.value"}
]}
]}
{:kind "=" :children [
{:kind :sym :name "kind"}
{:kind :str :value "bool"}
]}
{:kind :if :children [
{:kind :sym :name "node.value"}
{:kind :str :value "true"}
{:kind :str :value "false"}
]}
{:kind "=" :children [
{:kind :sym :name "kind"}
{:kind :str :value "str"}
]}
{:kind :call :children [
{:kind :sym :name "string->fennel"}
{:kind :sym :name "node.value"}
]}
{:kind "=" :children [
{:kind :sym :name "kind"}
{:kind :str :value "nil"}
]}
{:kind :str :value "nil"}
{:kind "=" :children [
{:kind :sym :name "kind"}
{:kind :str :value "sym"}
]}
{:kind :sym :name "node.name"}
{:kind "=" :children [
{:kind :sym :name "kind"}
{:kind :str :value "call"}
]}
{:kind ".." :children [
{:kind :str :value "("}
{:kind :call :children [
{:kind :sym :name "spaced"}
{:kind :sym :name "node"}
]}
{:kind :str :value ")"}
]}
{:kind "=" :children [
{:kind :sym :name "kind"}
{:kind :str :value "if"}
]}
{:kind ".." :children [
{:kind :str :value "(if "}
{:kind :call :children [
{:kind :sym :name "spaced"}
{:kind :sym :name "node"}
]}
{:kind :str :value ")"}
]}
{:kind "=" :children [
{:kind :sym :name "kind"}
{:kind :str :value "fennel-fn"}
]}
{:kind :call :children [
{:kind :sym :name "compile-fennel-fn"}
{:kind :sym :name "node"}
]}
{:kind "=" :children [
{:kind :sym :name "kind"}
{:kind :str :value "fennel-let"}
]}
{:kind :call :children [
{:kind :sym :name "compile-fennel-let"}
{:kind :sym :name "node"}
]}
{:kind "=" :children [
{:kind :sym :name "kind"}
{:kind :str :value "local"}
]}
{:kind ".." :children [
{:kind :str :value "(local "}
{:kind :sym :name "node.name"}
{:kind :str :value " "}
{:kind :call :children [
{:kind :sym :name "compile-child"}
{:kind :sym :name "node"}
{:kind :int :value 1}
]}
{:kind :str :value ")"}
]}
{:kind "=" :children [
{:kind :sym :name "kind"}
{:kind :str :value "fennel-var"}
]}
{:kind ".." :children [
{:kind :str :value "(var "}
{:kind :sym :name "node.name"}
{:kind :str :value " "}
{:kind :call :children [
{:kind :sym :name "compile-child"}
{:kind :sym :name "node"}
{:kind :int :value 1}
]}
{:kind :str :value ")"}
]}
{:kind "=" :children [
{:kind :sym :name "kind"}
{:kind :str :value "each"}
]}
{:kind ".." :children [
{:kind :str :value "(each ["}
{:kind :call :children [
{:kind :sym :name "table.concat"}
{:kind :sym :name "node.names"}
{:kind :str :value " "}
]}
{:kind :str :value " "}
{:kind :call :children [
{:kind :sym :name "compile-child"}
{:kind :sym :name "node"}
{:kind :int :value 1}
]}
{:kind :str :value "] "}
{:kind :call :children [
{:kind :sym :name "spaced-from"}
{:kind :sym :name "node"}
{:kind :int :value 2}
]}
{:kind :str :value ")"}
]}
{:kind "=" :children [
{:kind :sym :name "kind"}
{:kind :str :value "for"}
]}
{:kind ".." :children [
{:kind :str :value "(for ["}
{:kind :sym :name "node.name"}
{:kind :str :value " "}
{:kind :call :children [
{:kind :sym :name "compile-child"}
{:kind :sym :name "node"}
{:kind :int :value 1}
]}
{:kind :str :value " "}
{:kind :call :children [
{:kind :sym :name "compile-child"}
{:kind :sym :name "node"}
{:kind :int :value 2}
]}
{:kind :str :value " "}
{:kind :call :children [
{:kind :sym :name "compile-child"}
{:kind :sym :name "node"}
{:kind :int :value 3}
]}
{:kind :str :value "] "}
{:kind :call :children [
{:kind :sym :name "spaced-from"}
{:kind :sym :name "node"}
{:kind :int :value 4}
]}
{:kind :str :value ")"}
]}
{:kind "=" :children [
{:kind :sym :name "kind"}
{:kind :str :value "list"}
]}
{:kind ".." :children [
{:kind :str :value "["}
{:kind :call :children [
{:kind :sym :name "spaced"}
{:kind :sym :name "node"}
]}
{:kind :str :value "]"}
]}
{:kind "=" :children [
{:kind :sym :name "kind"}
{:kind :str :value "table"}
]}
{:kind :call :children [
{:kind :sym :name "compile-table"}
{:kind :sym :name "node"}
]}
{:kind "=" :children [
{:kind :sym :name "kind"}
{:kind :str :value "length"}
]}
{:kind ".." :children [
{:kind :str :value "(length "}
{:kind :call :children [
{:kind :sym :name "compile-child"}
{:kind :sym :name "node"}
{:kind :int :value 1}
]}
{:kind :str :value ")"}
]}
{:kind "." :children [
{:kind :sym :name "plain-forms"}
{:kind :sym :name "kind"}
]}
{:kind ".." :children [
{:kind :str :value "("}
{:kind :sym :name "kind"}
{:kind :str :value " "}
{:kind :call :children [
{:kind :sym :name "spaced"}
{:kind :sym :name "node"}
]}
{:kind :str :value ")"}
]}
{:kind "=" :children [
{:kind :sym :name "kind"}
{:kind :str :value "op"}
]}
{:kind ".." :children [
{:kind :str :value "("}
{:kind :call :children [
{:kind :sym :name "fennel-op"}
{:kind :sym :name "node.op"}
]}
{:kind :str :value " "}
{:kind :call :children [
{:kind :sym :name "spaced"}
{:kind :sym :name "node"}
]}
{:kind :str :value ")"}
]}
{:kind "=" :children [
{:kind :sym :name "kind"}
{:kind :str :value "fn"}
]}
{:kind ".." :children [
{:kind :str :value "(fn ["}
{:kind :call :children [
{:kind :sym :name "table.concat"}
{:kind :call :children [
{:kind :sym :name "map"}
{:kind :sym :name "fennel-name"}
{:kind :sym :name "node.params"}
]}
{:kind :str :value " "}
]}
{:kind :str :value "] "}
{:kind :call :children [
{:kind :sym :name "compile-child"}
{:kind :sym :name "node"}
{:kind :int :value 1}
]}
{:kind :str :value ")"}
]}
{:kind "=" :children [
{:kind :sym :name "kind"}
{:kind :str :value "var"}
]}
{:kind :call :children [
{:kind :sym :name "fennel-name"}
{:kind :sym :name "node.name"}
]}
{:kind "=" :children [
{:kind :sym :name "kind"}
{:kind :str :value "let"}
]}
{:kind :call :children [
{:kind :sym :name "compile-let"}
{:kind :sym :name "node"}
]}
{:kind "=" :children [
{:kind :sym :name "kind"}
{:kind :str :value "strop"}
]}
{:kind :call :children [
{:kind :sym :name "compile-strop"}
{:kind :sym :name "node"}
]}
{:kind "=" :children [
{:kind :sym :name "kind"}
{:kind :str :value "index"}
]}
{:kind ".." :children [
{:kind :str :value "(. "}
{:kind :call :children [
{:kind :sym :name "spaced"}
{:kind :sym :name "node"}
]}
{:kind :str :value ")"}
]}
{:kind "=" :children [
{:kind :sym :name "kind"}
{:kind :str :value "concat"}
]}
{:kind ".." :children [
{:kind :str :value "(let [r []] (each [_ v (ipairs "}
{:kind :call :children [
{:kind :sym :name "compile-child"}
{:kind :sym :name "node"}
{:kind :int :value 1}
]}
{:kind :str :value ")] (table.insert r v)) (each [_ v (ipairs "}
{:kind :call :children [
{:kind :sym :name "compile-child"}
{:kind :sym :name "node"}
{:kind :int :value 2}
]}
{:kind :str :value ")] (table.insert r v)) r)"}
]}
{:kind "=" :children [
{:kind :sym :name "kind"}
{:kind :str :value "field"}
]}
{:kind ".." :children [
{:kind :str :value "(. "}
{:kind :call :children [
{:kind :sym :name "compile-child"}
{:kind :sym :name "node"}
{:kind :int :value 1}
]}
{:kind :str :value " "}
{:kind :call :children [
{:kind :sym :name "string->fennel"}
{:kind :sym :name "node.name"}
]}
{:kind :str :value ")"}
]}
{:kind :call :children [
{:kind :sym :name "unknown"}
{:kind :sym :name "kind"}
]}
]}
]}
]}
]}
{:kind :sym :name "compile-node"}
]}
