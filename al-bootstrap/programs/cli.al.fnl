{:kind :do :children [
{:kind :local :name "store" :children [
{:kind :call :children [
{:kind :sym :name "require"}
{:kind :str :value "store"}
]}
]}
{:kind :local :name "check" :children [
{:kind :call :children [
{:kind :sym :name "require"}
{:kind :str :value "check"}
]}
]}
{:kind :local :name "fennel" :children [
{:kind :call :children [
{:kind :sym :name "require"}
{:kind :str :value "fennel"}
]}
]}
{:kind :local :name "edit" :children [
{:kind :call :children [
{:kind :sym :name "require"}
{:kind :str :value "edit"}
]}
]}
{:kind :fn :name "integer" :params ["s"] :children [
{:kind :if :children [
{:kind :and :children [
{:kind "=" :children [
{:kind :call :children [
{:kind :sym :name "type"}
{:kind :sym :name "s"}
]}
{:kind :str :value "string"}
]}
{:kind :call :children [
{:kind :sym :name "string.find"}
{:kind :sym :name "s"}
{:kind :str :value "^%-?%d+$"}
]}
]}
{:kind :call :children [
{:kind :sym :name "math.tointeger"}
{:kind :call :children [
{:kind :sym :name "tonumber"}
{:kind :sym :name "s"}
]}
]}
]}
]}
{:kind :fn :name "depth" :params ["s"] :children [
{:kind :if :children [
{:kind :and :children [
{:kind "=" :children [
{:kind :call :children [
{:kind :sym :name "type"}
{:kind :sym :name "s"}
]}
{:kind :str :value "string"}
]}
{:kind :call :children [
{:kind :sym :name "string.find"}
{:kind :sym :name "s"}
{:kind :str :value "^%d+$"}
]}
]}
{:kind :call :children [
{:kind :sym :name "math.tointeger"}
{:kind :call :children [
{:kind :sym :name "tonumber"}
{:kind :sym :name "s"}
]}
]}
]}
]}
{:kind :fn :name "print-line" :params ["text"] :children [
{:kind :call :children [
{:kind :sym :name "io.write"}
{:kind :sym :name "text"}
{:kind :str :value "\n"}
]}
{:kind :int :value 0}
]}
{:kind :fn :name "tree-args" :params ["args"] :children [
{:kind :let :names ["n" "a" "b" "c"] :children [
; n
{:kind :length :children [
{:kind :sym :name "args"}
]}
; a
{:kind "." :children [
{:kind :sym :name "args"}
{:kind :int :value 2}
]}
; b
{:kind "." :children [
{:kind :sym :name "args"}
{:kind :int :value 3}
]}
; c
{:kind "." :children [
{:kind :sym :name "args"}
{:kind :int :value 4}
]}
; in
{:kind :if :children [
{:kind :and :children [
{:kind "=" :children [
{:kind :sym :name "n"}
{:kind :int :value 2}
]}
{:kind :call :children [
{:kind :sym :name "integer"}
{:kind :sym :name "a"}
]}
]}
{:kind :table :keys ["id"] :children [
; "id"
{:kind :call :children [
{:kind :sym :name "integer"}
{:kind :sym :name "a"}
]}
]}
{:kind :and :children [
{:kind "=" :children [
{:kind :sym :name "n"}
{:kind :int :value 4}
]}
{:kind :call :children [
{:kind :sym :name "integer"}
{:kind :sym :name "a"}
]}
{:kind "=" :children [
{:kind :sym :name "b"}
{:kind :str :value "--depth"}
]}
{:kind :call :children [
{:kind :sym :name "depth"}
{:kind :sym :name "c"}
]}
]}
{:kind :table :keys ["id" "depth"] :children [
; "id"
{:kind :call :children [
{:kind :sym :name "integer"}
{:kind :sym :name "a"}
]}
; "depth"
{:kind :call :children [
{:kind :sym :name "depth"}
{:kind :sym :name "c"}
]}
]}
{:kind :and :children [
{:kind "=" :children [
{:kind :sym :name "n"}
{:kind :int :value 4}
]}
{:kind "=" :children [
{:kind :sym :name "a"}
{:kind :str :value "--depth"}
]}
{:kind :call :children [
{:kind :sym :name "depth"}
{:kind :sym :name "b"}
]}
{:kind :call :children [
{:kind :sym :name "integer"}
{:kind :sym :name "c"}
]}
]}
{:kind :table :keys ["id" "depth"] :children [
; "id"
{:kind :call :children [
{:kind :sym :name "integer"}
{:kind :sym :name "c"}
]}
; "depth"
{:kind :call :children [
{:kind :sym :name "depth"}
{:kind :sym :name "b"}
]}
]}
{:kind :and :children [
{:kind "=" :children [
{:kind :sym :name "n"}
{:kind :int :value 3}
]}
{:kind :call :children [
{:kind :sym :name "integer"}
{:kind :sym :name "a"}
]}
{:kind :call :children [
{:kind :sym :name "string.find"}
{:kind :sym :name "b"}
{:kind :str :value "^%-%-depth="}
]}
]}
{:kind :let :names ["d"] :children [
; d
{:kind :call :children [
{:kind :sym :name "depth"}
{:kind :call :children [
{:kind :sym :name "string.sub"}
{:kind :sym :name "b"}
{:kind :int :value 9}
]}
]}
; in
{:kind :if :children [
{:kind :sym :name "d"}
{:kind :table :keys ["id" "depth"] :children [
; "id"
{:kind :call :children [
{:kind :sym :name "integer"}
{:kind :sym :name "a"}
]}
; "depth"
{:kind :sym :name "d"}
]}
]}
]}
{:kind :and :children [
{:kind "=" :children [
{:kind :sym :name "n"}
{:kind :int :value 3}
]}
{:kind :call :children [
{:kind :sym :name "integer"}
{:kind :sym :name "b"}
]}
{:kind :call :children [
{:kind :sym :name "string.find"}
{:kind :sym :name "a"}
{:kind :str :value "^%-%-depth="}
]}
]}
{:kind :let :names ["d"] :children [
; d
{:kind :call :children [
{:kind :sym :name "depth"}
{:kind :call :children [
{:kind :sym :name "string.sub"}
{:kind :sym :name "a"}
{:kind :int :value 9}
]}
]}
; in
{:kind :if :children [
{:kind :sym :name "d"}
{:kind :table :keys ["id" "depth"] :children [
; "id"
{:kind :call :children [
{:kind :sym :name "integer"}
{:kind :sym :name "b"}
]}
; "depth"
{:kind :sym :name "d"}
]}
]}
]}
]}
]}
]}
{:kind :local :name "commands" :children [
{:kind :table :keys ["export" "compile" "show" "path" "parents"] :children [
; "export"
{:kind :fn :params ["s" "id"] :children [
{:kind :call :children [
{:kind :sym :name "print-line"}
{:kind :call :children [
{:kind :call :children [
{:kind :sym :name "require"}
{:kind :str :value "export"}
]}
{:kind :call :children [
{:kind :sym :name "store.load"}
{:kind :sym :name "s"}
{:kind :sym :name "id"}
]}
]}
]}
]}
; "compile"
{:kind :fn :params ["s" "id"] :children [
{:kind :call :children [
{:kind :sym :name "print-line"}
{:kind :call :children [
{:kind :call :children [
{:kind :sym :name "require"}
{:kind :str :value "seed"}
]}
{:kind :call :children [
{:kind :sym :name "store.load"}
{:kind :sym :name "s"}
{:kind :sym :name "id"}
]}
]}
]}
]}
; "show"
{:kind :fn :params ["s" "id"] :children [
{:kind :call :children [
{:kind :sym :name "print-line"}
{:kind :call :children [
{:kind :call :children [
{:kind :sym :name "require"}
{:kind :str :value "show"}
]}
{:kind :call :children [
{:kind :sym :name "store.load"}
{:kind :sym :name "s"}
{:kind :sym :name "id"}
]}
]}
]}
]}
; "path"
{:kind :fn :params ["s" "id"] :children [
{:kind :call :children [
{:kind :sym :name "print-line"}
{:kind :call :children [
{:kind :call :children [
{:kind :sym :name "require"}
{:kind :str :value "outline"}
]}
{:kind :call :children [
{:kind :sym :name "store.chains"}
{:kind :sym :name "s"}
{:kind :sym :name "id"}
]}
]}
]}
]}
; "parents"
{:kind :fn :params ["s" "id"] :children [
{:kind :each :names ["_" "parent"] :children [
{:kind :call :children [
{:kind :sym :name "ipairs"}
{:kind :call :children [
{:kind :sym :name "store.parents"}
{:kind :sym :name "s"}
{:kind :sym :name "id"}
]}
]}
{:kind :call :children [
{:kind :sym :name "io.write"}
{:kind "." :children [
{:kind :sym :name "parent"}
{:kind :int :value 1}
]}
{:kind :str :value " "}
{:kind "." :children [
{:kind :sym :name "parent"}
{:kind :int :value 2}
]}
{:kind :str :value "\n"}
]}
]}
{:kind :int :value 0}
]}
]}
]}
{:kind :fn :name "fail" :params ["message"] :children [
{:kind :call :children [
{:kind :sym :name "error"}
{:kind :sym :name "message"}
{:kind :int :value 0}
]}
]}
{:kind :fn :name "flag?" :params ["word"] :children [
{:kind :and :children [
{:kind "=" :children [
{:kind :str :value "-"}
{:kind :call :children [
{:kind :sym :name "string.sub"}
{:kind :sym :name "word"}
{:kind :int :value 1}
{:kind :int :value 1}
]}
]}
{:kind "not=" :children [
{:kind :sym :name "word"}
{:kind :str :value "-"}
]}
{:kind "=" :children [
{:kind :nil}
{:kind :call :children [
{:kind :sym :name "integer"}
{:kind :sym :name "word"}
]}
]}
]}
]}
{:kind :fn :name "parse-args" :params ["args" "spec"] :children [
{:kind :let :names ["positional" "options"] :children [
; positional
{:kind :list :children []}
; options
{:kind :table :keys [] :children []}
; in
{:kind :var :name "ok" :children [
{:kind :bool :value true}
]}
{:kind :var :name "current" :children [
{:kind :nil}
]}
{:kind :var :name "rest" :children [
{:kind :bool :value false}
]}
{:kind :for :name "i" :children [
{:kind :int :value 2}
{:kind :length :children [
{:kind :sym :name "args"}
]}
{:kind :int :value 1}
{:kind :let :names ["word" "eq" "option" "kind"] :children [
; word
{:kind "." :children [
{:kind :sym :name "args"}
{:kind :sym :name "i"}
]}
; eq
{:kind :call :children [
{:kind :sym :name "string.find"}
{:kind :sym :name "word"}
{:kind :str :value "="}
{:kind :int :value 1}
{:kind :bool :value true}
]}
; option
{:kind :if :children [
{:kind :and :children [
{:kind :sym :name "eq"}
{:kind "=" :children [
{:kind :str :value "--"}
{:kind :call :children [
{:kind :sym :name "string.sub"}
{:kind :sym :name "word"}
{:kind :int :value 1}
{:kind :int :value 2}
]}
]}
]}
{:kind :call :children [
{:kind :sym :name "string.sub"}
{:kind :sym :name "word"}
{:kind :int :value 1}
{:kind :- :children [
{:kind :sym :name "eq"}
{:kind :int :value 1}
]}
]}
{:kind :sym :name "word"}
]}
; kind
{:kind "." :children [
{:kind :sym :name "spec.options"}
{:kind :sym :name "option"}
]}
; in
{:kind :if :children [
{:kind :not :children [
{:kind :sym :name "ok"}
]}
{:kind :nil}
{:kind :sym :name "rest"}
{:kind :call :children [
{:kind :sym :name "table.insert"}
{:kind :sym :name "positional"}
{:kind :sym :name "word"}
]}
{:kind :or :children [
{:kind "=" :children [
{:kind :sym :name "word"}
{:kind :str :value "--help"}
]}
{:kind "=" :children [
{:kind :sym :name "word"}
{:kind :str :value "-h"}
]}
]}
{:kind :set :children [
{:kind :sym :name "ok"}
{:kind :bool :value false}
]}
{:kind "=" :children [
{:kind :sym :name "word"}
{:kind :str :value "--"}
]}
{:kind :do :children [
{:kind :set :children [
{:kind :sym :name "rest"}
{:kind :bool :value true}
]}
{:kind :set :children [
{:kind :sym :name "current"}
{:kind :nil}
]}
]}
{:kind :sym :name "kind"}
{:kind :do :children [
{:kind :if :children [
{:kind "=" :children [
{:kind :nil}
{:kind "." :children [
{:kind :sym :name "options"}
{:kind :sym :name "option"}
]}
]}
{:kind :set :children [
{:kind "." :children [
{:kind :sym :name "options"}
{:kind :sym :name "option"}
]}
{:kind :list :children []}
]}
{:kind "=" :children [
{:kind :sym :name "kind"}
{:kind :str :value "one"}
]}
{:kind :set :children [
{:kind :sym :name "ok"}
{:kind :bool :value false}
]}
]}
{:kind :if :children [
{:kind "=" :children [
{:kind :sym :name "option"}
{:kind :sym :name "word"}
]}
{:kind :set :children [
{:kind :sym :name "current"}
{:kind :sym :name "option"}
]}
{:kind :do :children [
{:kind :call :children [
{:kind :sym :name "table.insert"}
{:kind "." :children [
{:kind :sym :name "options"}
{:kind :sym :name "option"}
]}
{:kind :call :children [
{:kind :sym :name "string.sub"}
{:kind :sym :name "word"}
{:kind "+" :children [
{:kind :sym :name "eq"}
{:kind :int :value 1}
]}
]}
]}
{:kind :set :children [
{:kind :sym :name "current"}
{:kind :nil}
]}
]}
]}
]}
{:kind :and :children [
{:kind :sym :name "current"}
{:kind :not :children [
{:kind :call :children [
{:kind :sym :name "flag?"}
{:kind :sym :name "word"}
]}
]}
]}
{:kind :do :children [
{:kind :call :children [
{:kind :sym :name "table.insert"}
{:kind "." :children [
{:kind :sym :name "options"}
{:kind :sym :name "current"}
]}
{:kind :sym :name "word"}
]}
{:kind :if :children [
{:kind "=" :children [
{:kind :str :value "one"}
{:kind "." :children [
{:kind :sym :name "spec.options"}
{:kind :sym :name "current"}
]}
]}
{:kind :set :children [
{:kind :sym :name "current"}
{:kind :nil}
]}
]}
]}
{:kind :and :children [
{:kind :call :children [
{:kind :sym :name "flag?"}
{:kind :sym :name "word"}
]}
{:kind :not :children [
{:kind :sym :name "spec.hyphens"}
]}
]}
{:kind :set :children [
{:kind :sym :name "ok"}
{:kind :bool :value false}
]}
{:kind :do :children [
{:kind :call :children [
{:kind :sym :name "table.insert"}
{:kind :sym :name "positional"}
{:kind :sym :name "word"}
]}
{:kind :set :children [
{:kind :sym :name "current"}
{:kind :nil}
]}
]}
]}
]}
]}
{:kind :each :names ["option" "words"] :children [
{:kind :call :children [
{:kind :sym :name "pairs"}
{:kind :sym :name "options"}
]}
{:kind :if :children [
{:kind :or :children [
{:kind "=" :children [
{:kind :int :value 0}
{:kind :length :children [
{:kind :sym :name "words"}
]}
]}
{:kind :and :children [
{:kind "=" :children [
{:kind :str :value "one"}
{:kind "." :children [
{:kind :sym :name "spec.options"}
{:kind :sym :name "option"}
]}
]}
{:kind "not=" :children [
{:kind :int :value 1}
{:kind :length :children [
{:kind :sym :name "words"}
]}
]}
]}
]}
{:kind :set :children [
{:kind :sym :name "ok"}
{:kind :bool :value false}
]}
]}
]}
{:kind :if :children [
{:kind :sym :name "ok"}
{:kind :table :keys ["positional" "options"] :children [
; "positional"
{:kind :sym :name "positional"}
; "options"
{:kind :sym :name "options"}
]}
]}
]}
]}
{:kind :fn :name "ints" :params ["words"] :children [
{:kind :let :names ["out"] :children [
; out
{:kind :list :children []}
; in
{:kind :var :name "ok" :children [
{:kind :bool :value true}
]}
{:kind :each :names ["_" "word"] :children [
{:kind :call :children [
{:kind :sym :name "ipairs"}
{:kind :or :children [
{:kind :sym :name "words"}
{:kind :list :children []}
]}
]}
{:kind :let :names ["n"] :children [
; n
{:kind :call :children [
{:kind :sym :name "integer"}
{:kind :sym :name "word"}
]}
; in
{:kind :if :children [
{:kind :sym :name "n"}
{:kind :call :children [
{:kind :sym :name "table.insert"}
{:kind :sym :name "out"}
{:kind :sym :name "n"}
]}
{:kind :set :children [
{:kind :sym :name "ok"}
{:kind :bool :value false}
]}
]}
]}
]}
{:kind :if :children [
{:kind :sym :name "ok"}
{:kind :sym :name "out"}
]}
]}
]}
{:kind :fn :name "pair" :params ["word" "last"] :children [
{:kind :let :names ["at"] :children [
; at
{:kind :if :children [
{:kind :sym :name "last"}
{:kind :call :children [
{:kind :sym :name "string.match"}
{:kind :sym :name "word"}
{:kind :str :value "^.*()="}
]}
{:kind :call :children [
{:kind :sym :name "string.find"}
{:kind :sym :name "word"}
{:kind :str :value "="}
{:kind :int :value 1}
{:kind :bool :value true}
]}
]}
; in
{:kind :if :children [
{:kind :sym :name "at"}
{:kind :let :names ["id"] :children [
; id
{:kind :call :children [
{:kind :sym :name "integer"}
{:kind :call :children [
{:kind :sym :name "string.sub"}
{:kind :sym :name "word"}
{:kind "+" :children [
{:kind :sym :name "at"}
{:kind :int :value 1}
]}
]}
]}
; in
{:kind :if :children [
{:kind :sym :name "id"}
{:kind :table :keys ["name" "id"] :children [
; "name"
{:kind :call :children [
{:kind :sym :name "string.sub"}
{:kind :sym :name "word"}
{:kind :int :value 1}
{:kind :- :children [
{:kind :sym :name "at"}
{:kind :int :value 1}
]}
]}
; "id"
{:kind :sym :name "id"}
]}
]}
]}
]}
]}
]}
{:kind :fn :name "pairs-of" :params ["words" "last"] :children [
{:kind :let :names ["out"] :children [
; out
{:kind :list :children []}
; in
{:kind :var :name "ok" :children [
{:kind :bool :value true}
]}
{:kind :each :names ["_" "word"] :children [
{:kind :call :children [
{:kind :sym :name "ipairs"}
{:kind :sym :name "words"}
]}
{:kind :let :names ["p"] :children [
; p
{:kind :call :children [
{:kind :sym :name "pair"}
{:kind :sym :name "word"}
{:kind :sym :name "last"}
]}
; in
{:kind :if :children [
{:kind :sym :name "p"}
{:kind :call :children [
{:kind :sym :name "table.insert"}
{:kind :sym :name "out"}
{:kind :sym :name "p"}
]}
{:kind :set :children [
{:kind :sym :name "ok"}
{:kind :bool :value false}
]}
]}
]}
]}
{:kind :if :children [
{:kind :sym :name "ok"}
{:kind :sym :name "out"}
]}
]}
]}
{:kind :fn :name "insert-new" :params ["s" "built"] :children [
{:kind :if :children [
{:kind :sym :name "built.error"}
{:kind :call :children [
{:kind :sym :name "fail"}
{:kind :sym :name "built.error"}
]}
]}
{:kind :let :names ["node"] :children [
; node
{:kind :sym :name "built.node"}
; in
{:kind :if :children [
{:kind :sym :name "built.ids"}
{:kind :set :children [
{:kind :sym :name "node.children"}
{:kind :call :children [
{:kind :sym :name "store.refs"}
{:kind :sym :name "s"}
{:kind :sym :name "built.ids"}
]}
]}
]}
{:kind :let :names ["err"] :children [
; err
{:kind :call :children [
{:kind :sym :name "check"}
{:kind :sym :name "node"}
{:kind :bool :value true}
]}
; in
{:kind :if :children [
{:kind "not=" :children [
{:kind :sym :name "err"}
{:kind :str :value ""}
]}
{:kind :call :children [
{:kind :sym :name "fail"}
{:kind :sym :name "err"}
]}
]}
]}
{:kind :call :children [
{:kind :sym :name "print-line"}
{:kind :call :children [
{:kind :sym :name "store.insert"}
{:kind :sym :name "s"}
{:kind :sym :name "node"}
]}
]}
]}
]}
{:kind :local :name "no-options" :children [
{:kind :table :keys ["options"] :children [
; "options"
{:kind :table :keys [] :children []}
]}
]}
{:kind :local :name "with-hyphens" :children [
{:kind :table :keys ["options" "hyphens"] :children [
; "options"
{:kind :table :keys [] :children []}
; "hyphens"
{:kind :bool :value true}
]}
]}
{:kind :local :name "with-body" :children [
{:kind :table :keys ["options"] :children [
; "options"
{:kind :table :keys ["--body"] :children [
; "--body"
{:kind :str :value "many"}
]}
]}
]}
{:kind :fn :name "writer" :params ["spec" "build"] :children [
{:kind :fn :params ["args"] :children [
{:kind :let :names ["parsed"] :children [
; parsed
{:kind :call :children [
{:kind :sym :name "parse-args"}
{:kind :sym :name "args"}
{:kind :sym :name "spec"}
]}
; in
{:kind :if :children [
{:kind :sym :name "parsed"}
{:kind :let :names ["built"] :children [
; built
{:kind :call :children [
{:kind :sym :name "build"}
{:kind :sym :name "parsed.positional"}
{:kind :sym :name "parsed.options"}
]}
; in
{:kind :if :children [
{:kind :sym :name "built"}
{:kind :fn :params ["s"] :children [
{:kind :call :children [
{:kind :sym :name "insert-new"}
{:kind :sym :name "s"}
{:kind :sym :name "built"}
]}
]}
]}
]}
]}
]}
]}
]}
{:kind :fn :name "with-children" :params ["kind" "least"] :children [
{:kind :call :children [
{:kind :sym :name "writer"}
{:kind :sym :name "no-options"}
{:kind :fn :params ["p" "o"] :children [
{:kind :let :names ["ids"] :children [
; ids
{:kind :call :children [
{:kind :sym :name "ints"}
{:kind :sym :name "p"}
]}
; in
{:kind :if :children [
{:kind :and :children [
{:kind :sym :name "ids"}
{:kind ">=" :children [
{:kind :length :children [
{:kind :sym :name "ids"}
]}
{:kind :sym :name "least"}
]}
]}
{:kind :table :keys ["node" "ids"] :children [
; "node"
{:kind :table :keys ["kind"] :children [
; "kind"
{:kind :sym :name "kind"}
]}
; "ids"
{:kind :sym :name "ids"}
]}
]}
]}
]}
]}
]}
{:kind :fn :name "with-name" :params ["kind"] :children [
{:kind :call :children [
{:kind :sym :name "writer"}
{:kind :sym :name "no-options"}
{:kind :fn :params ["p" "o"] :children [
{:kind :let :names ["value"] :children [
; value
{:kind :call :children [
{:kind :sym :name "integer"}
{:kind "." :children [
{:kind :sym :name "p"}
{:kind :int :value 2}
]}
]}
; in
{:kind :if :children [
{:kind :and :children [
{:kind "=" :children [
{:kind :int :value 2}
{:kind :length :children [
{:kind :sym :name "p"}
]}
]}
{:kind :sym :name "value"}
]}
{:kind :table :keys ["node" "ids"] :children [
; "node"
{:kind :table :keys ["kind" "name"] :children [
; "kind"
{:kind :sym :name "kind"}
; "name"
{:kind "." :children [
{:kind :sym :name "p"}
{:kind :int :value 1}
]}
]}
; "ids"
{:kind :list :children [
{:kind :sym :name "value"}
]}
]}
]}
]}
]}
]}
]}
{:kind :fn :name "body-of" :params ["o"] :children [
{:kind :let :names ["body"] :children [
; body
{:kind :call :children [
{:kind :sym :name "ints"}
{:kind "." :children [
{:kind :sym :name "o"}
{:kind :str :value "--body"}
]}
]}
; in
{:kind :if :children [
{:kind :and :children [
{:kind :sym :name "body"}
{:kind "<" :children [
{:kind :int :value 0}
{:kind :length :children [
{:kind :sym :name "body"}
]}
]}
]}
{:kind :sym :name "body"}
]}
]}
]}
{:kind :fn :name "append" :params ["xs" "ys"] :children [
{:kind :let :names ["out"] :children [
; out
{:kind :list :children []}
; in
{:kind :each :names ["_" "x"] :children [
{:kind :call :children [
{:kind :sym :name "ipairs"}
{:kind :sym :name "xs"}
]}
{:kind :call :children [
{:kind :sym :name "table.insert"}
{:kind :sym :name "out"}
{:kind :sym :name "x"}
]}
]}
{:kind :each :names ["_" "y"] :children [
{:kind :call :children [
{:kind :sym :name "ipairs"}
{:kind :sym :name "ys"}
]}
{:kind :call :children [
{:kind :sym :name "table.insert"}
{:kind :sym :name "out"}
{:kind :sym :name "y"}
]}
]}
{:kind :sym :name "out"}
]}
]}
{:kind :local :name "operators" :children [
{:kind :table :keys ["+" "-" "*" "/" "//" "%" ".." "=" "not=" "<" ">" "<=" ">=" "and" "or" "not"] :children [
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
{:kind :fn :name "read-file" :params ["file"] :children [
{:kind :if :children [
{:kind "=" :children [
{:kind :sym :name "file"}
{:kind :str :value "-"}
]}
{:kind :call :children [
{:kind :sym :name "io.read"}
{:kind :str :value "a"}
]}
{:kind :let :names ["opened" "f" "reason" "prefix"] :children [
; opened
{:kind :list :children [
{:kind :call :children [
{:kind :sym :name "io.open"}
{:kind :sym :name "file"}
{:kind :str :value "rb"}
]}
]}
; f
{:kind "." :children [
{:kind :sym :name "opened"}
{:kind :int :value 1}
]}
; reason
{:kind :call :children [
{:kind :sym :name "tostring"}
{:kind "." :children [
{:kind :sym :name "opened"}
{:kind :int :value 2}
]}
]}
; prefix
{:kind ".." :children [
{:kind :sym :name "file"}
{:kind :str :value ": "}
]}
; in
{:kind :if :children [
{:kind "=" :children [
{:kind :nil}
{:kind :sym :name "f"}
]}
{:kind :call :children [
{:kind :sym :name "fail"}
{:kind ".." :children [
{:kind :str :value "couldn't read "}
{:kind :sym :name "file"}
{:kind :str :value ": "}
{:kind :if :children [
{:kind "=" :children [
{:kind :sym :name "prefix"}
{:kind :call :children [
{:kind :sym :name "string.sub"}
{:kind :sym :name "reason"}
{:kind :int :value 1}
{:kind :length :children [
{:kind :sym :name "prefix"}
]}
]}
]}
{:kind :call :children [
{:kind :sym :name "string.sub"}
{:kind :sym :name "reason"}
{:kind "+" :children [
{:kind :length :children [
{:kind :sym :name "prefix"}
]}
{:kind :int :value 1}
]}
]}
{:kind :sym :name "reason"}
]}
]}
]}
]}
{:kind :let :names ["text"] :children [
; text
{:kind :call :children [
{:kind :sym :name "f.read"}
{:kind :sym :name "f"}
{:kind :str :value "a"}
]}
; in
{:kind :call :children [
{:kind :sym :name "f.close"}
{:kind :sym :name "f"}
]}
{:kind :if :children [
{:kind "=" :children [
{:kind :nil}
{:kind :sym :name "text"}
]}
{:kind :call :children [
{:kind :sym :name "fail"}
{:kind ".." :children [
{:kind :str :value "couldn't read "}
{:kind :sym :name "file"}
]}
]}
]}
{:kind :sym :name "text"}
]}
]}
]}
]}
{:kind :fn :name "min-int?" :params ["form"] :children [
{:kind :and :children [
{:kind "=" :children [
{:kind :int :value 3}
{:kind :length :children [
{:kind :sym :name "form"}
]}
]}
{:kind :call :children [
{:kind :sym :name "fennel.sym?"}
{:kind "." :children [
{:kind :sym :name "form"}
{:kind :int :value 1}
]}
]}
{:kind "=" :children [
{:kind :str :value "-"}
{:kind :call :children [
{:kind :sym :name "tostring"}
{:kind "." :children [
{:kind :sym :name "form"}
{:kind :int :value 1}
]}
]}
]}
{:kind "=" :children [
{:kind :call :children [
{:kind :sym :name "math.type"}
{:kind "." :children [
{:kind :sym :name "form"}
{:kind :int :value 2}
]}
]}
{:kind :str :value "integer"}
]}
{:kind "=" :children [
{:kind "." :children [
{:kind :sym :name "form"}
{:kind :int :value 2}
]}
{:kind :int :value -9223372036854775807}
]}
{:kind "=" :children [
{:kind "." :children [
{:kind :sym :name "form"}
{:kind :int :value 3}
]}
{:kind :int :value 1}
]}
]}
]}
{:kind :fn :name "plain" :params ["form"] :children [
{:kind :let :names ["t"] :children [
; t
{:kind :call :children [
{:kind :sym :name "type"}
{:kind :sym :name "form"}
]}
; in
{:kind :if :children [
{:kind :or :children [
{:kind "=" :children [
{:kind :sym :name "t"}
{:kind :str :value "string"}
]}
{:kind "=" :children [
{:kind :sym :name "t"}
{:kind :str :value "boolean"}
]}
{:kind "=" :children [
{:kind :sym :name "t"}
{:kind :str :value "number"}
]}
]}
{:kind :sym :name "form"}
{:kind :call :children [
{:kind :sym :name "fennel.list?"}
{:kind :sym :name "form"}
]}
{:kind :if :children [
{:kind :call :children [
{:kind :sym :name "min-int?"}
{:kind :sym :name "form"}
]}
{:kind :sym :name "math.mininteger"}
{:kind :call :children [
{:kind :sym :name "fail"}
{:kind :str :value "the only list accepted is (- -9223372036854775807 1), the smallest integer"}
]}
]}
{:kind :call :children [
{:kind :sym :name "fennel.sequence?"}
{:kind :sym :name "form"}
]}
{:kind :let :names ["out"] :children [
; out
{:kind :list :children []}
; in
{:kind :each :names ["_" "item"] :children [
{:kind :call :children [
{:kind :sym :name "ipairs"}
{:kind :sym :name "form"}
]}
{:kind :call :children [
{:kind :sym :name "table.insert"}
{:kind :sym :name "out"}
{:kind :call :children [
{:kind :sym :name "plain"}
{:kind :sym :name "item"}
]}
]}
]}
{:kind :sym :name "out"}
]}
{:kind :call :children [
{:kind :sym :name "fennel.table?"}
{:kind :sym :name "form"}
]}
{:kind :let :names ["out"] :children [
; out
{:kind :table :keys [] :children []}
; in
{:kind :each :names ["_" "key"] :children [
{:kind :call :children [
{:kind :sym :name "ipairs"}
{:kind "." :children [
{:kind :call :children [
{:kind :sym :name "getmetatable"}
{:kind :sym :name "form"}
]}
{:kind :str :value "keys"}
]}
]}
{:kind :if :children [
{:kind "not=" :children [
{:kind :call :children [
{:kind :sym :name "type"}
{:kind :sym :name "key"}
]}
{:kind :str :value "string"}
]}
{:kind :call :children [
{:kind :sym :name "fail"}
{:kind ".." :children [
{:kind :str :value "table keys must be strings such as :kind, not "}
{:kind :call :children [
{:kind :sym :name "fennel.view"}
{:kind :sym :name "key"}
]}
]}
]}
]}
{:kind :if :children [
{:kind "not=" :children [
{:kind :nil}
{:kind "." :children [
{:kind :sym :name "out"}
{:kind :sym :name "key"}
]}
]}
{:kind :call :children [
{:kind :sym :name "fail"}
{:kind ".." :children [
{:kind :str :value "duplicate key :"}
{:kind :sym :name "key"}
]}
]}
]}
{:kind :set :children [
{:kind "." :children [
{:kind :sym :name "out"}
{:kind :sym :name "key"}
]}
{:kind :call :children [
{:kind :sym :name "plain"}
{:kind "." :children [
{:kind :sym :name "form"}
{:kind :sym :name "key"}
]}
]}
]}
]}
{:kind :sym :name "out"}
]}
{:kind :call :children [
{:kind :sym :name "fail"}
{:kind ".." :children [
{:kind :str :value "unexpected `"}
{:kind :call :children [
{:kind :sym :name "fennel.view"}
{:kind :sym :name "form"}
]}
{:kind :str :value "`: expected a table, sequence, string, :keyword, integer, true, or false"}
]}
]}
]}
]}
]}
{:kind :fn :name "read-tree" :params ["text" "file"] :children [
{:kind :let :names ["next-form" "read" "first"] :children [
; next-form
{:kind :call :children [
{:kind :sym :name "fennel.parser"}
{:kind :sym :name "text"}
{:kind :sym :name "file"}
{:kind :table :keys ["error-pinpoint"] :children [
; "error-pinpoint"
{:kind :bool :value false}
]}
]}
; read
{:kind :fn :params [] :children [
{:kind :let :names ["outcome"] :children [
; outcome
{:kind :list :children [
{:kind :call :children [
{:kind :sym :name "pcall"}
{:kind :sym :name "next-form"}
]}
]}
; in
{:kind :if :children [
{:kind :not :children [
{:kind "." :children [
{:kind :sym :name "outcome"}
{:kind :int :value 1}
]}
]}
{:kind :call :children [
{:kind :sym :name "fail"}
{:kind :call :children [
{:kind :sym :name "string.match"}
{:kind :call :children [
{:kind :sym :name "tostring"}
{:kind "." :children [
{:kind :sym :name "outcome"}
{:kind :int :value 2}
]}
]}
{:kind :str :value "^[^\n]*"}
]}
]}
]}
{:kind :sym :name "outcome"}
]}
]}
; first
{:kind :call :children [
{:kind :sym :name "read"}
]}
; in
{:kind :if :children [
{:kind :not :children [
{:kind "." :children [
{:kind :sym :name "first"}
{:kind :int :value 2}
]}
]}
{:kind :call :children [
{:kind :sym :name "fail"}
{:kind :str :value "the file holds no tree"}
]}
]}
{:kind :if :children [
{:kind "." :children [
{:kind :call :children [
{:kind :sym :name "read"}
]}
{:kind :int :value 2}
]}
{:kind :call :children [
{:kind :sym :name "fail"}
{:kind :str :value "unexpected text after the tree: a file holds one tree"}
]}
]}
{:kind :call :children [
{:kind :sym :name "plain"}
{:kind "." :children [
{:kind :sym :name "first"}
{:kind :int :value 3}
]}
]}
]}
]}
{:kind :fn :name "import" :params ["s" "file"] :children [
{:kind :let :names ["text" "outcome"] :children [
; text
{:kind :call :children [
{:kind :sym :name "read-file"}
{:kind :sym :name "file"}
]}
; outcome
{:kind :list :children [
{:kind :call :children [
{:kind :sym :name "pcall"}
{:kind :fn :params [] :children [
{:kind :let :names ["tree" "err"] :children [
; tree
{:kind :call :children [
{:kind :sym :name "read-tree"}
{:kind :sym :name "text"}
{:kind :sym :name "file"}
]}
; err
{:kind :call :children [
{:kind :sym :name "check"}
{:kind :sym :name "tree"}
]}
; in
{:kind :if :children [
{:kind "not=" :children [
{:kind :sym :name "err"}
{:kind :str :value ""}
]}
{:kind :call :children [
{:kind :sym :name "fail"}
{:kind :sym :name "err"}
]}
]}
{:kind :call :children [
{:kind :sym :name "store.insert"}
{:kind :sym :name "s"}
{:kind :sym :name "tree"}
]}
]}
]}
]}
]}
; in
{:kind :if :children [
{:kind "." :children [
{:kind :sym :name "outcome"}
{:kind :int :value 1}
]}
{:kind :call :children [
{:kind :sym :name "print-line"}
{:kind "." :children [
{:kind :sym :name "outcome"}
{:kind :int :value 2}
]}
]}
{:kind :call :children [
{:kind :sym :name "fail"}
{:kind ".." :children [
{:kind :str :value "couldn't import "}
{:kind :sym :name "file"}
{:kind :str :value ": "}
{:kind :call :children [
{:kind :sym :name "tostring"}
{:kind "." :children [
{:kind :sym :name "outcome"}
{:kind :int :value 2}
]}
]}
]}
]}
]}
]}
]}
{:kind :fn :name "cycle-error" :params ["parent" "child"] :children [
{:kind ".." :children [
{:kind :str :value "can't put entity "}
{:kind :sym :name "child"}
{:kind :str :value " under entity "}
{:kind :sym :name "parent"}
{:kind :str :value ": "}
{:kind :sym :name "parent"}
{:kind :str :value " is inside "}
{:kind :sym :name "child"}
{:kind :str :value "'s subtree, so the tree would contain itself"}
]}
]}
{:kind :fn :name "checked" :params ["result"] :children [
{:kind :if :children [
{:kind :sym :name "result.error"}
{:kind :call :children [
{:kind :sym :name "fail"}
{:kind :sym :name "result.error"}
]}
]}
{:kind :let :names ["unstored"] :children [
; unstored
{:kind :table :keys [] :children []}
; in
{:kind :each :names ["k" "v"] :children [
{:kind :call :children [
{:kind :sym :name "pairs"}
{:kind :sym :name "result.node"}
]}
{:kind :if :children [
{:kind "not=" :children [
{:kind :sym :name "k"}
{:kind :str :value "id"}
]}
{:kind :set :children [
{:kind "." :children [
{:kind :sym :name "unstored"}
{:kind :sym :name "k"}
]}
{:kind :sym :name "v"}
]}
]}
]}
{:kind :let :names ["err"] :children [
; err
{:kind :call :children [
{:kind :sym :name "check"}
{:kind :sym :name "unstored"}
{:kind :bool :value true}
]}
; in
{:kind :if :children [
{:kind "not=" :children [
{:kind :sym :name "err"}
{:kind :str :value ""}
]}
{:kind :call :children [
{:kind :sym :name "fail"}
{:kind :sym :name "err"}
]}
]}
]}
]}
{:kind :sym :name "result.node"}
]}
{:kind :fn :name "edit-one" :params ["s" "id" "request" "child-id"] :children [
{:kind :set :children [
{:kind :sym :name "request.node"}
{:kind :call :children [
{:kind :sym :name "store.node"}
{:kind :sym :name "s"}
{:kind :sym :name "id"}
]}
]}
{:kind :if :children [
{:kind :sym :name "child-id"}
{:kind :set :children [
{:kind :sym :name "request.child"}
{:kind "." :children [
{:kind :call :children [
{:kind :sym :name "store.refs"}
{:kind :sym :name "s"}
{:kind :list :children [
{:kind :sym :name "child-id"}
]}
]}
{:kind :int :value 1}
]}
]}
]}
{:kind :let :names ["result"] :children [
; result
{:kind :call :children [
{:kind :sym :name "edit"}
{:kind :sym :name "request"}
]}
; in
{:kind :if :children [
{:kind :and :children [
{:kind :sym :name "child-id"}
{:kind :not :children [
{:kind :sym :name "result.error"}
]}
{:kind :call :children [
{:kind :sym :name "store.within?"}
{:kind :sym :name "s"}
{:kind :sym :name "child-id"}
{:kind :sym :name "id"}
]}
]}
{:kind :call :children [
{:kind :sym :name "fail"}
{:kind :call :children [
{:kind :sym :name "cycle-error"}
{:kind :sym :name "id"}
{:kind :sym :name "child-id"}
]}
]}
]}
{:kind :call :children [
{:kind :sym :name "store.update"}
{:kind :sym :name "s"}
{:kind :list :children [
{:kind :call :children [
{:kind :sym :name "checked"}
{:kind :sym :name "result"}
]}
]}
]}
{:kind :int :value 0}
]}
]}
{:kind :fn :name "replace-all" :params ["s" "old" "new"] :children [
{:kind :let :names ["places" "nodes" "seen"] :children [
; places
{:kind :call :children [
{:kind :sym :name "store.parents"}
{:kind :sym :name "s"}
{:kind :sym :name "old"}
]}
; nodes
{:kind :list :children []}
; seen
{:kind :table :keys [] :children []}
; in
{:kind :if :children [
{:kind "=" :children [
{:kind :int :value 0}
{:kind :length :children [
{:kind :sym :name "places"}
]}
]}
{:kind :call :children [
{:kind :sym :name "fail"}
{:kind ".." :children [
{:kind :str :value "entity "}
{:kind :sym :name "old"}
{:kind :str :value " has no parent; it is a root, so use the other entity's ID in its place"}
]}
]}
]}
{:kind :let :names ["child"] :children [
; child
{:kind "." :children [
{:kind :call :children [
{:kind :sym :name "store.refs"}
{:kind :sym :name "s"}
{:kind :list :children [
{:kind :sym :name "new"}
]}
]}
{:kind :int :value 1}
]}
; in
{:kind :each :names ["_" "place"] :children [
{:kind :call :children [
{:kind :sym :name "ipairs"}
{:kind :sym :name "places"}
]}
{:kind :let :names ["parent"] :children [
; parent
{:kind "." :children [
{:kind :sym :name "place"}
{:kind :int :value 1}
]}
; in
{:kind :if :children [
{:kind :not :children [
{:kind "." :children [
{:kind :sym :name "seen"}
{:kind :sym :name "parent"}
]}
]}
{:kind :do :children [
{:kind :set :children [
{:kind "." :children [
{:kind :sym :name "seen"}
{:kind :sym :name "parent"}
]}
{:kind :bool :value true}
]}
{:kind :if :children [
{:kind :call :children [
{:kind :sym :name "store.within?"}
{:kind :sym :name "s"}
{:kind :sym :name "new"}
{:kind :sym :name "parent"}
]}
{:kind :call :children [
{:kind :sym :name "fail"}
{:kind :call :children [
{:kind :sym :name "cycle-error"}
{:kind :sym :name "parent"}
{:kind :sym :name "new"}
]}
]}
]}
{:kind :call :children [
{:kind :sym :name "table.insert"}
{:kind :sym :name "nodes"}
{:kind :call :children [
{:kind :sym :name "checked"}
{:kind :call :children [
{:kind :sym :name "edit"}
{:kind :table :keys ["command" "node" "old" "child"] :children [
; "command"
{:kind :str :value "replace"}
; "node"
{:kind :call :children [
{:kind :sym :name "store.node"}
{:kind :sym :name "s"}
{:kind :sym :name "parent"}
]}
; "old"
{:kind :sym :name "old"}
; "child"
{:kind :sym :name "child"}
]}
]}
]}
]}
]}
]}
]}
]}
{:kind :call :children [
{:kind :sym :name "store.update"}
{:kind :sym :name "s"}
{:kind :sym :name "nodes"}
]}
{:kind :int :value 0}
]}
]}
]}
{:kind :fn :name "editor" :params ["spec" "build"] :children [
{:kind :fn :params ["args"] :children [
{:kind :let :names ["parsed"] :children [
; parsed
{:kind :call :children [
{:kind :sym :name "parse-args"}
{:kind :sym :name "args"}
{:kind :sym :name "spec"}
]}
; in
{:kind :if :children [
{:kind :sym :name "parsed"}
{:kind :call :children [
{:kind :sym :name "build"}
{:kind :sym :name "parsed.positional"}
{:kind :sym :name "parsed.options"}
]}
]}
]}
]}
]}
{:kind :fn :name "id-position" :params ["p"] :children [
{:kind :let :names ["id" "position"] :children [
; id
{:kind :call :children [
{:kind :sym :name "integer"}
{:kind "." :children [
{:kind :sym :name "p"}
{:kind :int :value 1}
]}
]}
; position
{:kind :call :children [
{:kind :sym :name "depth"}
{:kind "." :children [
{:kind :sym :name "p"}
{:kind :int :value 2}
]}
]}
; in
{:kind :if :children [
{:kind :and :children [
{:kind :sym :name "id"}
{:kind :sym :name "position"}
]}
{:kind :table :keys ["id" "position"] :children [
; "id"
{:kind :sym :name "id"}
; "position"
{:kind :sym :name "position"}
]}
]}
]}
]}
{:kind :local :name "writers" :children [
{:kind :table :keys ["import" "insert-literal" "insert-bool" "insert-string" "insert-nil" "insert-sym" "insert-if" "insert-call" "insert-list" "insert-length" "insert-do" "insert-dot" "insert-set" "insert-local" "insert-var" "insert-fn" "insert-let" "insert-each" "insert-for" "insert-table" "insert-op" "set-child" "insert-child" "remove-child" "replace" "set-value" "set-name" "set-op" "set-params" "set-names"] :children [
; "import"
{:kind :fn :params ["args"] :children [
{:kind :let :names ["file"] :children [
; file
{:kind "." :children [
{:kind :sym :name "args"}
{:kind :int :value 2}
]}
; in
{:kind :if :children [
{:kind :and :children [
{:kind "=" :children [
{:kind :int :value 2}
{:kind :length :children [
{:kind :sym :name "args"}
]}
]}
{:kind :or :children [
{:kind "=" :children [
{:kind :sym :name "file"}
{:kind :str :value "-"}
]}
{:kind :not :children [
{:kind :call :children [
{:kind :sym :name "flag?"}
{:kind :sym :name "file"}
]}
]}
]}
]}
{:kind :fn :params ["s"] :children [
{:kind :call :children [
{:kind :sym :name "import"}
{:kind :sym :name "s"}
{:kind :sym :name "file"}
]}
]}
]}
]}
]}
; "insert-literal"
{:kind :call :children [
{:kind :sym :name "writer"}
{:kind :sym :name "no-options"}
{:kind :fn :params ["p" "o"] :children [
{:kind :let :names ["value"] :children [
; value
{:kind :call :children [
{:kind :sym :name "integer"}
{:kind "." :children [
{:kind :sym :name "p"}
{:kind :int :value 1}
]}
]}
; in
{:kind :if :children [
{:kind :and :children [
{:kind "=" :children [
{:kind :int :value 1}
{:kind :length :children [
{:kind :sym :name "p"}
]}
]}
{:kind :sym :name "value"}
]}
{:kind :table :keys ["node"] :children [
; "node"
{:kind :table :keys ["kind" "value"] :children [
; "kind"
{:kind :str :value "int"}
; "value"
{:kind :sym :name "value"}
]}
]}
]}
]}
]}
]}
; "insert-bool"
{:kind :call :children [
{:kind :sym :name "writer"}
{:kind :sym :name "no-options"}
{:kind :fn :params ["p" "o"] :children [
{:kind :let :names ["word"] :children [
; word
{:kind "." :children [
{:kind :sym :name "p"}
{:kind :int :value 1}
]}
; in
{:kind :if :children [
{:kind "=" :children [
{:kind :int :value 1}
{:kind :length :children [
{:kind :sym :name "p"}
]}
]}
{:kind :table :keys ["node"] :children [
; "node"
{:kind :table :keys ["kind" "value"] :children [
; "kind"
{:kind :str :value "bool"}
; "value"
{:kind :if :children [
{:kind "=" :children [
{:kind :sym :name "word"}
{:kind :str :value "true"}
]}
{:kind :bool :value true}
{:kind "=" :children [
{:kind :sym :name "word"}
{:kind :str :value "false"}
]}
{:kind :bool :value false}
{:kind :sym :name "word"}
]}
]}
]}
]}
]}
]}
]}
; "insert-string"
{:kind :call :children [
{:kind :sym :name "writer"}
{:kind :sym :name "with-hyphens"}
{:kind :fn :params ["p" "o"] :children [
{:kind :if :children [
{:kind "=" :children [
{:kind :int :value 1}
{:kind :length :children [
{:kind :sym :name "p"}
]}
]}
{:kind :table :keys ["node"] :children [
; "node"
{:kind :table :keys ["kind" "value"] :children [
; "kind"
{:kind :str :value "str"}
; "value"
{:kind "." :children [
{:kind :sym :name "p"}
{:kind :int :value 1}
]}
]}
]}
]}
]}
]}
; "insert-nil"
{:kind :call :children [
{:kind :sym :name "writer"}
{:kind :sym :name "no-options"}
{:kind :fn :params ["p" "o"] :children [
{:kind :if :children [
{:kind "=" :children [
{:kind :int :value 0}
{:kind :length :children [
{:kind :sym :name "p"}
]}
]}
{:kind :table :keys ["node"] :children [
; "node"
{:kind :table :keys ["kind"] :children [
; "kind"
{:kind :str :value "nil"}
]}
]}
]}
]}
]}
; "insert-sym"
{:kind :call :children [
{:kind :sym :name "writer"}
{:kind :sym :name "no-options"}
{:kind :fn :params ["p" "o"] :children [
{:kind :if :children [
{:kind "=" :children [
{:kind :int :value 1}
{:kind :length :children [
{:kind :sym :name "p"}
]}
]}
{:kind :table :keys ["node"] :children [
; "node"
{:kind :table :keys ["kind" "name"] :children [
; "kind"
{:kind :str :value "sym"}
; "name"
{:kind "." :children [
{:kind :sym :name "p"}
{:kind :int :value 1}
]}
]}
]}
]}
]}
]}
; "insert-if"
{:kind :call :children [
{:kind :sym :name "with-children"}
{:kind :str :value "if"}
{:kind :int :value 2}
]}
; "insert-call"
{:kind :call :children [
{:kind :sym :name "with-children"}
{:kind :str :value "call"}
{:kind :int :value 1}
]}
; "insert-list"
{:kind :call :children [
{:kind :sym :name "with-children"}
{:kind :str :value "list"}
{:kind :int :value 0}
]}
; "insert-length"
{:kind :call :children [
{:kind :sym :name "writer"}
{:kind :sym :name "no-options"}
{:kind :fn :params ["p" "o"] :children [
{:kind :let :names ["ids"] :children [
; ids
{:kind :call :children [
{:kind :sym :name "ints"}
{:kind :sym :name "p"}
]}
; in
{:kind :if :children [
{:kind :and :children [
{:kind :sym :name "ids"}
{:kind "=" :children [
{:kind :int :value 1}
{:kind :length :children [
{:kind :sym :name "ids"}
]}
]}
]}
{:kind :table :keys ["node" "ids"] :children [
; "node"
{:kind :table :keys ["kind"] :children [
; "kind"
{:kind :str :value "length"}
]}
; "ids"
{:kind :sym :name "ids"}
]}
]}
]}
]}
]}
; "insert-do"
{:kind :call :children [
{:kind :sym :name "with-children"}
{:kind :str :value "do"}
{:kind :int :value 1}
]}
; "insert-dot"
{:kind :call :children [
{:kind :sym :name "with-children"}
{:kind :str :value "."}
{:kind :int :value 2}
]}
; "insert-set"
{:kind :call :children [
{:kind :sym :name "writer"}
{:kind :sym :name "no-options"}
{:kind :fn :params ["p" "o"] :children [
{:kind :let :names ["ids"] :children [
; ids
{:kind :call :children [
{:kind :sym :name "ints"}
{:kind :sym :name "p"}
]}
; in
{:kind :if :children [
{:kind :and :children [
{:kind :sym :name "ids"}
{:kind "=" :children [
{:kind :int :value 2}
{:kind :length :children [
{:kind :sym :name "ids"}
]}
]}
]}
{:kind :table :keys ["node" "ids"] :children [
; "node"
{:kind :table :keys ["kind"] :children [
; "kind"
{:kind :str :value "set"}
]}
; "ids"
{:kind :sym :name "ids"}
]}
]}
]}
]}
]}
; "insert-local"
{:kind :call :children [
{:kind :sym :name "with-name"}
{:kind :str :value "local"}
]}
; "insert-var"
{:kind :call :children [
{:kind :sym :name "with-name"}
{:kind :str :value "var"}
]}
; "insert-fn"
{:kind :call :children [
{:kind :sym :name "writer"}
{:kind :table :keys ["options"] :children [
; "options"
{:kind :table :keys ["--body" "--name"] :children [
; "--body"
{:kind :str :value "many"}
; "--name"
{:kind :str :value "one"}
]}
]}
{:kind :fn :params ["p" "o"] :children [
{:kind :let :names ["body"] :children [
; body
{:kind :call :children [
{:kind :sym :name "body-of"}
{:kind :sym :name "o"}
]}
; in
{:kind :if :children [
{:kind :sym :name "body"}
{:kind :table :keys ["node" "ids"] :children [
; "node"
{:kind :table :keys ["kind" "name" "params"] :children [
; "kind"
{:kind :str :value "fn"}
; "name"
{:kind :let :names ["name"] :children [
; name
{:kind "." :children [
{:kind :sym :name "o"}
{:kind :str :value "--name"}
]}
; in
{:kind :if :children [
{:kind :sym :name "name"}
{:kind "." :children [
{:kind :sym :name "name"}
{:kind :int :value 1}
]}
]}
]}
; "params"
{:kind :sym :name "p"}
]}
; "ids"
{:kind :sym :name "body"}
]}
]}
]}
]}
]}
; "insert-let"
{:kind :call :children [
{:kind :sym :name "writer"}
{:kind :sym :name "with-body"}
{:kind :fn :params ["p" "o"] :children [
{:kind :let :names ["body" "bindings"] :children [
; body
{:kind :call :children [
{:kind :sym :name "body-of"}
{:kind :sym :name "o"}
]}
; bindings
{:kind :call :children [
{:kind :sym :name "pairs-of"}
{:kind :sym :name "p"}
{:kind :bool :value false}
]}
; in
{:kind :if :children [
{:kind :and :children [
{:kind :sym :name "body"}
{:kind :sym :name "bindings"}
{:kind "<" :children [
{:kind :int :value 0}
{:kind :length :children [
{:kind :sym :name "bindings"}
]}
]}
]}
{:kind :let :names ["names" "ids"] :children [
; names
{:kind :list :children []}
; ids
{:kind :list :children []}
; in
{:kind :each :names ["_" "b"] :children [
{:kind :call :children [
{:kind :sym :name "ipairs"}
{:kind :sym :name "bindings"}
]}
{:kind :call :children [
{:kind :sym :name "table.insert"}
{:kind :sym :name "names"}
{:kind :sym :name "b.name"}
]}
{:kind :call :children [
{:kind :sym :name "table.insert"}
{:kind :sym :name "ids"}
{:kind :sym :name "b.id"}
]}
]}
{:kind :table :keys ["node" "ids"] :children [
; "node"
{:kind :table :keys ["kind" "names"] :children [
; "kind"
{:kind :str :value "let"}
; "names"
{:kind :sym :name "names"}
]}
; "ids"
{:kind :call :children [
{:kind :sym :name "append"}
{:kind :sym :name "ids"}
{:kind :sym :name "body"}
]}
]}
]}
]}
]}
]}
]}
; "insert-each"
{:kind :call :children [
{:kind :sym :name "writer"}
{:kind :table :keys ["options"] :children [
; "options"
{:kind :table :keys ["--body" "--iterator"] :children [
; "--body"
{:kind :str :value "many"}
; "--iterator"
{:kind :str :value "one"}
]}
]}
{:kind :fn :params ["p" "o"] :children [
{:kind :let :names ["body" "iterator"] :children [
; body
{:kind :call :children [
{:kind :sym :name "body-of"}
{:kind :sym :name "o"}
]}
; iterator
{:kind :call :children [
{:kind :sym :name "ints"}
{:kind "." :children [
{:kind :sym :name "o"}
{:kind :str :value "--iterator"}
]}
]}
; in
{:kind :if :children [
{:kind :and :children [
{:kind :sym :name "body"}
{:kind :sym :name "iterator"}
{:kind "<" :children [
{:kind :int :value 0}
{:kind :length :children [
{:kind :sym :name "p"}
]}
]}
]}
{:kind :table :keys ["node" "ids"] :children [
; "node"
{:kind :table :keys ["kind" "names"] :children [
; "kind"
{:kind :str :value "each"}
; "names"
{:kind :sym :name "p"}
]}
; "ids"
{:kind :call :children [
{:kind :sym :name "append"}
{:kind :sym :name "iterator"}
{:kind :sym :name "body"}
]}
]}
]}
]}
]}
]}
; "insert-for"
{:kind :call :children [
{:kind :sym :name "writer"}
{:kind :sym :name "with-body"}
{:kind :fn :params ["p" "o"] :children [
{:kind :let :names ["body" "bounds"] :children [
; body
{:kind :call :children [
{:kind :sym :name "body-of"}
{:kind :sym :name "o"}
]}
; bounds
{:kind :call :children [
{:kind :sym :name "ints"}
{:kind :list :children [
{:kind "." :children [
{:kind :sym :name "p"}
{:kind :int :value 2}
]}
{:kind "." :children [
{:kind :sym :name "p"}
{:kind :int :value 3}
]}
{:kind "." :children [
{:kind :sym :name "p"}
{:kind :int :value 4}
]}
]}
]}
; in
{:kind :if :children [
{:kind :and :children [
{:kind :sym :name "body"}
{:kind :sym :name "bounds"}
{:kind "=" :children [
{:kind :int :value 4}
{:kind :length :children [
{:kind :sym :name "p"}
]}
]}
{:kind "=" :children [
{:kind :int :value 3}
{:kind :length :children [
{:kind :sym :name "bounds"}
]}
]}
]}
{:kind :table :keys ["node" "ids"] :children [
; "node"
{:kind :table :keys ["kind" "name"] :children [
; "kind"
{:kind :str :value "for"}
; "name"
{:kind "." :children [
{:kind :sym :name "p"}
{:kind :int :value 1}
]}
]}
; "ids"
{:kind :call :children [
{:kind :sym :name "append"}
{:kind :sym :name "bounds"}
{:kind :sym :name "body"}
]}
]}
]}
]}
]}
]}
; "insert-table"
{:kind :call :children [
{:kind :sym :name "writer"}
{:kind :sym :name "no-options"}
{:kind :fn :params ["p" "o"] :children [
{:kind :let :names ["entries"] :children [
; entries
{:kind :call :children [
{:kind :sym :name "pairs-of"}
{:kind :sym :name "p"}
{:kind :bool :value true}
]}
; in
{:kind :if :children [
{:kind :sym :name "entries"}
{:kind :let :names ["keys" "ids"] :children [
; keys
{:kind :list :children []}
; ids
{:kind :list :children []}
; in
{:kind :each :names ["_" "e"] :children [
{:kind :call :children [
{:kind :sym :name "ipairs"}
{:kind :sym :name "entries"}
]}
{:kind :call :children [
{:kind :sym :name "table.insert"}
{:kind :sym :name "keys"}
{:kind :sym :name "e.name"}
]}
{:kind :call :children [
{:kind :sym :name "table.insert"}
{:kind :sym :name "ids"}
{:kind :sym :name "e.id"}
]}
]}
{:kind :table :keys ["node" "ids"] :children [
; "node"
{:kind :table :keys ["kind" "keys"] :children [
; "kind"
{:kind :str :value "table"}
; "keys"
{:kind :sym :name "keys"}
]}
; "ids"
{:kind :sym :name "ids"}
]}
]}
]}
]}
]}
]}
; "insert-op"
{:kind :call :children [
{:kind :sym :name "writer"}
{:kind :sym :name "with-hyphens"}
{:kind :fn :params ["p" "o"] :children [
{:kind :let :names ["op" "ids"] :children [
; op
{:kind "." :children [
{:kind :sym :name "p"}
{:kind :int :value 1}
]}
; ids
{:kind :call :children [
{:kind :sym :name "ints"}
{:kind :list :children [
{:kind :call :children [
{:kind :sym :name "table.unpack"}
{:kind :sym :name "p"}
{:kind :int :value 2}
]}
]}
]}
; in
{:kind :if :children [
{:kind :and :children [
{:kind :sym :name "op"}
{:kind :sym :name "ids"}
]}
{:kind :if :children [
{:kind "=" :children [
{:kind :sym :name "op"}
{:kind :str :value "length"}
]}
{:kind :table :keys ["node" "ids"] :children [
; "node"
{:kind :table :keys ["kind"] :children [
; "kind"
{:kind :str :value "length"}
]}
; "ids"
{:kind :sym :name "ids"}
]}
{:kind "." :children [
{:kind :sym :name "operators"}
{:kind :sym :name "op"}
]}
{:kind :table :keys ["node" "ids"] :children [
; "node"
{:kind :table :keys ["kind"] :children [
; "kind"
{:kind :sym :name "op"}
]}
; "ids"
{:kind :sym :name "ids"}
]}
{:kind :table :keys ["error"] :children [
; "error"
{:kind ".." :children [
{:kind :str :value "invalid operator: "}
{:kind :sym :name "op"}
{:kind :str :value " (expected +, -, *, /, //, %, .., =, not=, <, >, <=, >=, and, or, or not (and length, the length kind))"}
]}
]}
]}
]}
]}
]}
]}
; "set-child"
{:kind :call :children [
{:kind :sym :name "editor"}
{:kind :sym :name "no-options"}
{:kind :fn :params ["p" "o"] :children [
{:kind :let :names ["at" "child"] :children [
; at
{:kind :call :children [
{:kind :sym :name "id-position"}
{:kind :sym :name "p"}
]}
; child
{:kind :call :children [
{:kind :sym :name "integer"}
{:kind "." :children [
{:kind :sym :name "p"}
{:kind :int :value 3}
]}
]}
; in
{:kind :if :children [
{:kind :and :children [
{:kind "=" :children [
{:kind :int :value 3}
{:kind :length :children [
{:kind :sym :name "p"}
]}
]}
{:kind :sym :name "at"}
{:kind :sym :name "child"}
]}
{:kind :fn :params ["s"] :children [
{:kind :call :children [
{:kind :sym :name "edit-one"}
{:kind :sym :name "s"}
{:kind :sym :name "at.id"}
{:kind :table :keys ["command" "position"] :children [
; "command"
{:kind :str :value "set-child"}
; "position"
{:kind :sym :name "at.position"}
]}
{:kind :sym :name "child"}
]}
]}
]}
]}
]}
]}
; "insert-child"
{:kind :call :children [
{:kind :sym :name "editor"}
{:kind :table :keys ["options"] :children [
; "options"
{:kind :table :keys ["--name"] :children [
; "--name"
{:kind :str :value "one"}
]}
]}
{:kind :fn :params ["p" "o"] :children [
{:kind :let :names ["at" "child" "names"] :children [
; at
{:kind :call :children [
{:kind :sym :name "id-position"}
{:kind :sym :name "p"}
]}
; child
{:kind :call :children [
{:kind :sym :name "integer"}
{:kind "." :children [
{:kind :sym :name "p"}
{:kind :int :value 3}
]}
]}
; names
{:kind "." :children [
{:kind :sym :name "o"}
{:kind :str :value "--name"}
]}
; in
{:kind :if :children [
{:kind :and :children [
{:kind "=" :children [
{:kind :int :value 3}
{:kind :length :children [
{:kind :sym :name "p"}
]}
]}
{:kind :sym :name "at"}
{:kind :sym :name "child"}
]}
{:kind :fn :params ["s"] :children [
{:kind :call :children [
{:kind :sym :name "edit-one"}
{:kind :sym :name "s"}
{:kind :sym :name "at.id"}
{:kind :table :keys ["command" "position" "name"] :children [
; "command"
{:kind :str :value "insert-child"}
; "position"
{:kind :sym :name "at.position"}
; "name"
{:kind :if :children [
{:kind :sym :name "names"}
{:kind "." :children [
{:kind :sym :name "names"}
{:kind :int :value 1}
]}
]}
]}
{:kind :sym :name "child"}
]}
]}
]}
]}
]}
]}
; "remove-child"
{:kind :call :children [
{:kind :sym :name "editor"}
{:kind :sym :name "no-options"}
{:kind :fn :params ["p" "o"] :children [
{:kind :let :names ["at"] :children [
; at
{:kind :call :children [
{:kind :sym :name "id-position"}
{:kind :sym :name "p"}
]}
; in
{:kind :if :children [
{:kind :and :children [
{:kind "=" :children [
{:kind :int :value 2}
{:kind :length :children [
{:kind :sym :name "p"}
]}
]}
{:kind :sym :name "at"}
]}
{:kind :fn :params ["s"] :children [
{:kind :call :children [
{:kind :sym :name "edit-one"}
{:kind :sym :name "s"}
{:kind :sym :name "at.id"}
{:kind :table :keys ["command" "position"] :children [
; "command"
{:kind :str :value "remove-child"}
; "position"
{:kind :sym :name "at.position"}
]}
]}
]}
]}
]}
]}
]}
; "replace"
{:kind :call :children [
{:kind :sym :name "editor"}
{:kind :sym :name "no-options"}
{:kind :fn :params ["p" "o"] :children [
{:kind :let :names ["ids"] :children [
; ids
{:kind :call :children [
{:kind :sym :name "ints"}
{:kind :sym :name "p"}
]}
; in
{:kind :if :children [
{:kind :and :children [
{:kind :sym :name "ids"}
{:kind "=" :children [
{:kind :int :value 2}
{:kind :length :children [
{:kind :sym :name "ids"}
]}
]}
]}
{:kind :fn :params ["s"] :children [
{:kind :call :children [
{:kind :sym :name "replace-all"}
{:kind :sym :name "s"}
{:kind "." :children [
{:kind :sym :name "ids"}
{:kind :int :value 1}
]}
{:kind "." :children [
{:kind :sym :name "ids"}
{:kind :int :value 2}
]}
]}
]}
]}
]}
]}
]}
; "set-value"
{:kind :call :children [
{:kind :sym :name "editor"}
{:kind :sym :name "with-hyphens"}
{:kind :fn :params ["p" "o"] :children [
{:kind :let :names ["id"] :children [
; id
{:kind :call :children [
{:kind :sym :name "integer"}
{:kind "." :children [
{:kind :sym :name "p"}
{:kind :int :value 1}
]}
]}
; in
{:kind :if :children [
{:kind :and :children [
{:kind "=" :children [
{:kind :int :value 2}
{:kind :length :children [
{:kind :sym :name "p"}
]}
]}
{:kind :sym :name "id"}
]}
{:kind :fn :params ["s"] :children [
{:kind :call :children [
{:kind :sym :name "edit-one"}
{:kind :sym :name "s"}
{:kind :sym :name "id"}
{:kind :table :keys ["command" "value"] :children [
; "command"
{:kind :str :value "set-value"}
; "value"
{:kind "." :children [
{:kind :sym :name "p"}
{:kind :int :value 2}
]}
]}
]}
]}
]}
]}
]}
]}
; "set-name"
{:kind :call :children [
{:kind :sym :name "editor"}
{:kind :sym :name "no-options"}
{:kind :fn :params ["p" "o"] :children [
{:kind :let :names ["id"] :children [
; id
{:kind :call :children [
{:kind :sym :name "integer"}
{:kind "." :children [
{:kind :sym :name "p"}
{:kind :int :value 1}
]}
]}
; in
{:kind :if :children [
{:kind :and :children [
{:kind :sym :name "id"}
{:kind :or :children [
{:kind "=" :children [
{:kind :int :value 1}
{:kind :length :children [
{:kind :sym :name "p"}
]}
]}
{:kind "=" :children [
{:kind :int :value 2}
{:kind :length :children [
{:kind :sym :name "p"}
]}
]}
]}
]}
{:kind :fn :params ["s"] :children [
{:kind :call :children [
{:kind :sym :name "edit-one"}
{:kind :sym :name "s"}
{:kind :sym :name "id"}
{:kind :table :keys ["command" "name"] :children [
; "command"
{:kind :str :value "set-name"}
; "name"
{:kind "." :children [
{:kind :sym :name "p"}
{:kind :int :value 2}
]}
]}
]}
]}
]}
]}
]}
]}
; "set-op"
{:kind :call :children [
{:kind :sym :name "editor"}
{:kind :sym :name "with-hyphens"}
{:kind :fn :params ["p" "o"] :children [
{:kind :let :names ["id"] :children [
; id
{:kind :call :children [
{:kind :sym :name "integer"}
{:kind "." :children [
{:kind :sym :name "p"}
{:kind :int :value 1}
]}
]}
; in
{:kind :if :children [
{:kind :and :children [
{:kind "=" :children [
{:kind :int :value 2}
{:kind :length :children [
{:kind :sym :name "p"}
]}
]}
{:kind :sym :name "id"}
]}
{:kind :fn :params ["s"] :children [
{:kind :call :children [
{:kind :sym :name "edit-one"}
{:kind :sym :name "s"}
{:kind :sym :name "id"}
{:kind :table :keys ["command" "op"] :children [
; "command"
{:kind :str :value "set-op"}
; "op"
{:kind "." :children [
{:kind :sym :name "p"}
{:kind :int :value 2}
]}
]}
]}
]}
]}
]}
]}
]}
; "set-params"
{:kind :call :children [
{:kind :sym :name "editor"}
{:kind :sym :name "no-options"}
{:kind :fn :params ["p" "o"] :children [
{:kind :let :names ["id"] :children [
; id
{:kind :call :children [
{:kind :sym :name "integer"}
{:kind "." :children [
{:kind :sym :name "p"}
{:kind :int :value 1}
]}
]}
; in
{:kind :if :children [
{:kind :sym :name "id"}
{:kind :fn :params ["s"] :children [
{:kind :call :children [
{:kind :sym :name "edit-one"}
{:kind :sym :name "s"}
{:kind :sym :name "id"}
{:kind :table :keys ["command" "params"] :children [
; "command"
{:kind :str :value "set-params"}
; "params"
{:kind :list :children [
{:kind :call :children [
{:kind :sym :name "table.unpack"}
{:kind :sym :name "p"}
{:kind :int :value 2}
]}
]}
]}
]}
]}
]}
]}
]}
]}
; "set-names"
{:kind :call :children [
{:kind :sym :name "editor"}
{:kind :sym :name "no-options"}
{:kind :fn :params ["p" "o"] :children [
{:kind :let :names ["id"] :children [
; id
{:kind :call :children [
{:kind :sym :name "integer"}
{:kind "." :children [
{:kind :sym :name "p"}
{:kind :int :value 1}
]}
]}
; in
{:kind :if :children [
{:kind :and :children [
{:kind :sym :name "id"}
{:kind "<" :children [
{:kind :int :value 1}
{:kind :length :children [
{:kind :sym :name "p"}
]}
]}
]}
{:kind :fn :params ["s"] :children [
{:kind :call :children [
{:kind :sym :name "edit-one"}
{:kind :sym :name "s"}
{:kind :sym :name "id"}
{:kind :table :keys ["command" "names"] :children [
; "command"
{:kind :str :value "set-names"}
; "names"
{:kind :list :children [
{:kind :call :children [
{:kind :sym :name "table.unpack"}
{:kind :sym :name "p"}
{:kind :int :value 2}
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
{:kind :fn :name "plan" :params ["argv"] :children [
{:kind :let :names ["db" "first" "args"] :children [
; db
{:kind :if :children [
{:kind "=" :children [
{:kind "." :children [
{:kind :sym :name "argv"}
{:kind :int :value 1}
]}
{:kind :str :value "--db"}
]}
{:kind "." :children [
{:kind :sym :name "argv"}
{:kind :int :value 2}
]}
{:kind :and :children [
{:kind "." :children [
{:kind :sym :name "argv"}
{:kind :int :value 1}
]}
{:kind :call :children [
{:kind :sym :name "string.find"}
{:kind "." :children [
{:kind :sym :name "argv"}
{:kind :int :value 1}
]}
{:kind :str :value "^%-%-db="}
]}
]}
{:kind :call :children [
{:kind :sym :name "string.sub"}
{:kind "." :children [
{:kind :sym :name "argv"}
{:kind :int :value 1}
]}
{:kind :int :value 6}
]}
]}
; first
{:kind :if :children [
{:kind "=" :children [
{:kind "." :children [
{:kind :sym :name "argv"}
{:kind :int :value 1}
]}
{:kind :str :value "--db"}
]}
{:kind :int :value 3}
{:kind :int :value 2}
]}
; args
{:kind :list :children []}
; in
{:kind :for :name "i" :children [
{:kind :sym :name "first"}
{:kind :length :children [
{:kind :sym :name "argv"}
]}
{:kind :int :value 1}
{:kind :call :children [
{:kind :sym :name "table.insert"}
{:kind :sym :name "args"}
{:kind "." :children [
{:kind :sym :name "argv"}
{:kind :sym :name "i"}
]}
]}
]}
{:kind :let :names ["name"] :children [
; name
{:kind "." :children [
{:kind :sym :name "args"}
{:kind :int :value 1}
]}
; in
{:kind :if :children [
{:kind :or :children [
{:kind "=" :children [
{:kind :nil}
{:kind :sym :name "db"}
]}
{:kind "=" :children [
{:kind :sym :name "db"}
{:kind :str :value ""}
]}
]}
{:kind :nil}
{:kind "=" :children [
{:kind :sym :name "name"}
{:kind :str :value "tree"}
]}
{:kind :let :names ["parsed"] :children [
; parsed
{:kind :call :children [
{:kind :sym :name "tree-args"}
{:kind :sym :name "args"}
]}
; in
{:kind :if :children [
{:kind :sym :name "parsed"}
{:kind :table :keys ["db" "run"] :children [
; "db"
{:kind :sym :name "db"}
; "run"
{:kind :fn :params ["s"] :children [
{:kind :call :children [
{:kind :sym :name "print-line"}
{:kind :call :children [
{:kind :call :children [
{:kind :sym :name "require"}
{:kind :str :value "outline"}
]}
{:kind :table :keys ["tree" "max-depth"] :children [
; "tree"
{:kind :call :children [
{:kind :sym :name "store.load"}
{:kind :sym :name "s"}
{:kind :sym :name "parsed.id"}
]}
; "max-depth"
{:kind :sym :name "parsed.depth"}
]}
]}
]}
]}
]}
]}
]}
{:kind :and :children [
{:kind "." :children [
{:kind :sym :name "commands"}
{:kind :sym :name "name"}
]}
{:kind "=" :children [
{:kind :int :value 2}
{:kind :length :children [
{:kind :sym :name "args"}
]}
]}
{:kind :call :children [
{:kind :sym :name "integer"}
{:kind "." :children [
{:kind :sym :name "args"}
{:kind :int :value 2}
]}
]}
]}
{:kind :let :names ["run" "id"] :children [
; run
{:kind "." :children [
{:kind :sym :name "commands"}
{:kind :sym :name "name"}
]}
; id
{:kind :call :children [
{:kind :sym :name "integer"}
{:kind "." :children [
{:kind :sym :name "args"}
{:kind :int :value 2}
]}
]}
; in
{:kind :table :keys ["db" "run"] :children [
; "db"
{:kind :sym :name "db"}
; "run"
{:kind :fn :params ["s"] :children [
{:kind :call :children [
{:kind :sym :name "run"}
{:kind :sym :name "s"}
{:kind :sym :name "id"}
]}
]}
]}
]}
{:kind "." :children [
{:kind :sym :name "writers"}
{:kind :sym :name "name"}
]}
{:kind :let :names ["run"] :children [
; run
{:kind :call :children [
{:kind "." :children [
{:kind :sym :name "writers"}
{:kind :sym :name "name"}
]}
{:kind :sym :name "args"}
]}
; in
{:kind :if :children [
{:kind :sym :name "run"}
{:kind :table :keys ["db" "run"] :children [
; "db"
{:kind :sym :name "db"}
; "run"
{:kind :sym :name "run"}
]}
]}
]}
]}
]}
]}
]}
{:kind :fn :name "quote-arg" :params ["s"] :children [
{:kind ".." :children [
{:kind :str :value "'"}
{:kind :call :children [
{:kind :sym :name "string.gsub"}
{:kind :sym :name "s"}
{:kind :str :value "'"}
{:kind :str :value "'\\''"}
]}
{:kind :str :value "'"}
]}
]}
{:kind :fn :name "hand-to-rust" :params ["argv"] :children [
{:kind :let :names ["rust" "words"] :children [
; rust
{:kind :call :children [
{:kind :sym :name "os.getenv"}
{:kind :str :value "AL_RUST"}
]}
; words
{:kind :list :children []}
; in
{:kind :if :children [
{:kind "=" :children [
{:kind :nil}
{:kind :sym :name "rust"}
]}
{:kind :do :children [
{:kind :call :children [
{:kind :sym :name "io.stderr.write"}
{:kind :sym :name "io.stderr"}
{:kind :str :value "error: AL_RUST isn't set, so `al` can't run this command; run it through bin/al\n"}
]}
{:kind :int :value 1}
]}
{:kind :do :children [
{:kind :call :children [
{:kind :sym :name "table.insert"}
{:kind :sym :name "words"}
{:kind :call :children [
{:kind :sym :name "quote-arg"}
{:kind :sym :name "rust"}
]}
]}
{:kind :each :names ["_" "word"] :children [
{:kind :call :children [
{:kind :sym :name "ipairs"}
{:kind :sym :name "argv"}
]}
{:kind :call :children [
{:kind :sym :name "table.insert"}
{:kind :sym :name "words"}
{:kind :call :children [
{:kind :sym :name "quote-arg"}
{:kind :sym :name "word"}
]}
]}
]}
{:kind :call :children [
{:kind :sym :name "io.stdout.flush"}
{:kind :sym :name "io.stdout"}
]}
{:kind :let :names ["status"] :children [
; status
{:kind :list :children [
{:kind :call :children [
{:kind :sym :name "os.execute"}
{:kind :call :children [
{:kind :sym :name "table.concat"}
{:kind :sym :name "words"}
{:kind :str :value " "}
]}
]}
]}
; in
{:kind :if :children [
{:kind "=" :children [
{:kind "." :children [
{:kind :sym :name "status"}
{:kind :int :value 2}
]}
{:kind :str :value "signal"}
]}
{:kind "+" :children [
{:kind :int :value 128}
{:kind "." :children [
{:kind :sym :name "status"}
{:kind :int :value 3}
]}
]}
{:kind "." :children [
{:kind :sym :name "status"}
{:kind :int :value 3}
]}
]}
]}
]}
]}
]}
]}
{:kind :fn :params ["argv"] :children [
{:kind :let :names ["found"] :children [
; found
{:kind :call :children [
{:kind :sym :name "plan"}
{:kind :sym :name "argv"}
]}
; in
{:kind :if :children [
{:kind "=" :children [
{:kind :nil}
{:kind :sym :name "found"}
]}
{:kind :call :children [
{:kind :sym :name "hand-to-rust"}
{:kind :sym :name "argv"}
]}
{:kind :let :names ["outcome"] :children [
; outcome
{:kind :list :children [
{:kind :call :children [
{:kind :sym :name "pcall"}
{:kind :fn :params [] :children [
{:kind :call :children [
{:kind :sym :name "found.run"}
{:kind :call :children [
{:kind :sym :name "store.open"}
{:kind :sym :name "found.db"}
]}
]}
]}
]}
]}
; in
{:kind :if :children [
{:kind "." :children [
{:kind :sym :name "outcome"}
{:kind :int :value 1}
]}
{:kind "." :children [
{:kind :sym :name "outcome"}
{:kind :int :value 2}
]}
{:kind :do :children [
{:kind :call :children [
{:kind :sym :name "io.stderr.write"}
{:kind :sym :name "io.stderr"}
{:kind ".." :children [
{:kind :str :value "error: "}
{:kind :call :children [
{:kind :sym :name "tostring"}
{:kind "." :children [
{:kind :sym :name "outcome"}
{:kind :int :value 2}
]}
]}
{:kind :str :value "\n"}
]}
]}
{:kind :int :value 1}
]}
]}
]}
]}
]}
]}
]}
