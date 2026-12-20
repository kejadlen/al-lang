{:kind :do :children [
{:kind :local :name "store" :children [
{:kind :call :children [
{:kind :sym :name "require"}
{:kind :str :value "store"}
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
