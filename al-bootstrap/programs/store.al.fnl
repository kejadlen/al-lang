{:kind :do :children [
{:kind :local :name "sqlite" :children [
{:kind :call :children [
{:kind :sym :name "require"}
{:kind :str :value "lsqlite3"}
]}
]}
{:kind :local :name "schema" :children [
{:kind :str :value "PRAGMA foreign_keys = ON;\n\nBEGIN;\n\nCREATE TABLE IF NOT EXISTS entities (\n    id INTEGER PRIMARY KEY AUTOINCREMENT\n);\n\nCREATE TABLE IF NOT EXISTS literals (\n    entity_id INTEGER PRIMARY KEY REFERENCES entities(id),\n    value INTEGER NOT NULL\n);\n\nCREATE TABLE IF NOT EXISTS booleans (\n    entity_id INTEGER PRIMARY KEY REFERENCES entities(id),\n    value INTEGER NOT NULL CHECK(value IN (0, 1))\n);\n\nCREATE TABLE IF NOT EXISTS conditionals (\n    entity_id INTEGER PRIMARY KEY REFERENCES entities(id)\n);\n\nCREATE TABLE IF NOT EXISTS calls (\n    entity_id INTEGER PRIMARY KEY REFERENCES entities(id)\n);\n\nCREATE TABLE IF NOT EXISTS strings (\n    entity_id INTEGER PRIMARY KEY REFERENCES entities(id),\n    value TEXT NOT NULL\n);\n\nCREATE TABLE IF NOT EXISTS lists (\n    entity_id INTEGER PRIMARY KEY REFERENCES entities(id)\n);\n\nCREATE TABLE IF NOT EXISTS lengths (\n    entity_id INTEGER PRIMARY KEY REFERENCES entities(id)\n);\n\nCREATE TABLE IF NOT EXISTS nils (\n    entity_id INTEGER PRIMARY KEY REFERENCES entities(id)\n);\n\nCREATE TABLE IF NOT EXISTS syms (\n    entity_id INTEGER PRIMARY KEY REFERENCES entities(id)\n);\n\nCREATE TABLE IF NOT EXISTS fns (\n    entity_id INTEGER PRIMARY KEY REFERENCES entities(id),\n    name TEXT\n);\n\nCREATE TABLE IF NOT EXISTS lets (\n    entity_id INTEGER PRIMARY KEY REFERENCES entities(id)\n);\n\nCREATE TABLE IF NOT EXISTS dos (\n    entity_id INTEGER PRIMARY KEY REFERENCES entities(id)\n);\n\nCREATE TABLE IF NOT EXISTS locals (\n    entity_id INTEGER PRIMARY KEY REFERENCES entities(id)\n);\n\nCREATE TABLE IF NOT EXISTS vars (\n    entity_id INTEGER PRIMARY KEY REFERENCES entities(id)\n);\n\nCREATE TABLE IF NOT EXISTS sets (\n    entity_id INTEGER PRIMARY KEY REFERENCES entities(id)\n);\n\nCREATE TABLE IF NOT EXISTS eachs (\n    entity_id INTEGER PRIMARY KEY REFERENCES entities(id)\n);\n\nCREATE TABLE IF NOT EXISTS fors (\n    entity_id INTEGER PRIMARY KEY REFERENCES entities(id)\n);\n\nCREATE TABLE IF NOT EXISTS kv_tables (\n    entity_id INTEGER PRIMARY KEY REFERENCES entities(id)\n);\n\nCREATE TABLE IF NOT EXISTS dots (\n    entity_id INTEGER PRIMARY KEY REFERENCES entities(id)\n);\n\nCREATE TABLE IF NOT EXISTS operators (\n    entity_id INTEGER PRIMARY KEY REFERENCES entities(id),\n    operator TEXT NOT NULL CHECK(operator IN ('+', '-', '*', '/', '//', '%', '..', '=', 'not=', '<', '>', '<=', '>=', 'and', 'or', 'not'))\n);\n\nCREATE TABLE IF NOT EXISTS children (\n    parent_id INTEGER NOT NULL REFERENCES entities(id),\n    child_id INTEGER NOT NULL REFERENCES entities(id),\n    position INTEGER NOT NULL,\n    UNIQUE(parent_id, position)\n);\n\nCREATE TABLE IF NOT EXISTS names (\n    entity_id INTEGER NOT NULL REFERENCES entities(id),\n    position INTEGER NOT NULL,\n    name TEXT NOT NULL,\n    UNIQUE(entity_id, position)\n);\n\nCOMMIT;"}
]}
{:kind :fn :name "fail" :params ["message"] :children [
{:kind :call :children [
{:kind :sym :name "error"}
{:kind :sym :name "message"}
{:kind :int :value 0}
]}
]}
{:kind :fn :name "query" :params ["s" "sql" "id"] :children [
{:kind :let :names ["stmt" "rows"] :children [
; stmt
{:kind :call :children [
{:kind :sym :name "s.prepare"}
{:kind :sym :name "s"}
{:kind :sym :name "sql"}
]}
; rows
{:kind :list :children []}
; in
{:kind :if :children [
{:kind "=" :children [
{:kind :nil}
{:kind :sym :name "stmt"}
]}
{:kind :call :children [
{:kind :sym :name "fail"}
{:kind ".." :children [
{:kind :str :value "couldn't read the store: "}
{:kind :call :children [
{:kind :sym :name "s.errmsg"}
{:kind :sym :name "s"}
]}
]}
]}
]}
{:kind :call :children [
{:kind :sym :name "stmt.bind_values"}
{:kind :sym :name "stmt"}
{:kind :sym :name "id"}
]}
{:kind :each :names ["row"] :children [
{:kind :call :children [
{:kind :sym :name "stmt.nrows"}
{:kind :sym :name "stmt"}
]}
{:kind :call :children [
{:kind :sym :name "table.insert"}
{:kind :sym :name "rows"}
{:kind :sym :name "row"}
]}
]}
{:kind :call :children [
{:kind :sym :name "stmt.finalize"}
{:kind :sym :name "stmt"}
]}
{:kind :sym :name "rows"}
]}
]}
{:kind :fn :name "column" :params ["rows" "key"] :children [
{:kind :let :names ["out"] :children [
; out
{:kind :list :children []}
; in
{:kind :each :names ["_" "row"] :children [
{:kind :call :children [
{:kind :sym :name "ipairs"}
{:kind :sym :name "rows"}
]}
{:kind :call :children [
{:kind :sym :name "table.insert"}
{:kind :sym :name "out"}
{:kind "." :children [
{:kind :sym :name "row"}
{:kind :sym :name "key"}
]}
]}
]}
{:kind :sym :name "out"}
]}
]}
{:kind :fn :name "open" :params ["path"] :children [
{:kind :let :names ["s"] :children [
; s
{:kind :call :children [
{:kind :sym :name "sqlite.open"}
{:kind :sym :name "path"}
]}
; in
{:kind :if :children [
{:kind "=" :children [
{:kind :nil}
{:kind :sym :name "s"}
]}
{:kind :call :children [
{:kind :sym :name "fail"}
{:kind ".." :children [
{:kind :str :value "couldn't open "}
{:kind :sym :name "path"}
]}
]}
]}
{:kind :if :children [
{:kind "not=" :children [
{:kind :int :value 0}
{:kind :call :children [
{:kind :sym :name "s.exec"}
{:kind :sym :name "s"}
{:kind :sym :name "schema"}
]}
]}
{:kind :call :children [
{:kind :sym :name "fail"}
{:kind ".." :children [
{:kind :str :value "couldn't open "}
{:kind :sym :name "path"}
{:kind :str :value ": "}
{:kind :call :children [
{:kind :sym :name "s.errmsg"}
{:kind :sym :name "s"}
]}
]}
]}
]}
{:kind :sym :name "s"}
]}
]}
{:kind :fn :name "one" :params ["s" "sql" "id"] :children [
{:kind "." :children [
{:kind :call :children [
{:kind :sym :name "query"}
{:kind :sym :name "s"}
{:kind :sym :name "sql"}
{:kind :sym :name "id"}
]}
{:kind :int :value 1}
]}
]}
{:kind :fn :name "children-of" :params ["s" "id"] :children [
{:kind :call :children [
{:kind :sym :name "column"}
{:kind :call :children [
{:kind :sym :name "query"}
{:kind :sym :name "s"}
{:kind :str :value "SELECT child_id FROM children WHERE parent_id = ? ORDER BY position"}
{:kind :sym :name "id"}
]}
{:kind :str :value "child_id"}
]}
]}
{:kind :fn :name "names-of" :params ["s" "id"] :children [
{:kind :call :children [
{:kind :sym :name "column"}
{:kind :call :children [
{:kind :sym :name "query"}
{:kind :sym :name "s"}
{:kind :str :value "SELECT name FROM names WHERE entity_id = ? ORDER BY position"}
{:kind :sym :name "id"}
]}
{:kind :str :value "name"}
]}
]}
{:kind :local :name "markers" :children [
{:kind :list :children [
{:kind :list :children [
{:kind :str :value "conditionals"}
{:kind :str :value "if"}
]}
{:kind :list :children [
{:kind :str :value "calls"}
{:kind :str :value "call"}
]}
{:kind :list :children [
{:kind :str :value "lists"}
{:kind :str :value "list"}
]}
{:kind :list :children [
{:kind :str :value "lengths"}
{:kind :str :value "length"}
]}
{:kind :list :children [
{:kind :str :value "nils"}
{:kind :str :value "nil"}
]}
{:kind :list :children [
{:kind :str :value "syms"}
{:kind :str :value "sym"}
]}
{:kind :list :children [
{:kind :str :value "lets"}
{:kind :str :value "let"}
]}
{:kind :list :children [
{:kind :str :value "dos"}
{:kind :str :value "do"}
]}
{:kind :list :children [
{:kind :str :value "locals"}
{:kind :str :value "local"}
]}
{:kind :list :children [
{:kind :str :value "vars"}
{:kind :str :value "var"}
]}
{:kind :list :children [
{:kind :str :value "sets"}
{:kind :str :value "set"}
]}
{:kind :list :children [
{:kind :str :value "eachs"}
{:kind :str :value "each"}
]}
{:kind :list :children [
{:kind :str :value "fors"}
{:kind :str :value "for"}
]}
{:kind :list :children [
{:kind :str :value "kv_tables"}
{:kind :str :value "table"}
]}
{:kind :list :children [
{:kind :str :value "dots"}
{:kind :str :value "."}
]}
]}
]}
{:kind :fn :name "kind-of" :params ["s" "id"] :children [
{:kind :var :name "found" :children [
{:kind :nil}
]}
{:kind :let :names ["int" "bool" "str" "op" "fun"] :children [
; int
{:kind :call :children [
{:kind :sym :name "one"}
{:kind :sym :name "s"}
{:kind :str :value "SELECT value FROM literals WHERE entity_id = ?"}
{:kind :sym :name "id"}
]}
; bool
{:kind :call :children [
{:kind :sym :name "one"}
{:kind :sym :name "s"}
{:kind :str :value "SELECT value FROM booleans WHERE entity_id = ?"}
{:kind :sym :name "id"}
]}
; str
{:kind :call :children [
{:kind :sym :name "one"}
{:kind :sym :name "s"}
{:kind :str :value "SELECT value FROM strings WHERE entity_id = ?"}
{:kind :sym :name "id"}
]}
; op
{:kind :call :children [
{:kind :sym :name "one"}
{:kind :sym :name "s"}
{:kind :str :value "SELECT operator FROM operators WHERE entity_id = ?"}
{:kind :sym :name "id"}
]}
; fun
{:kind :call :children [
{:kind :sym :name "one"}
{:kind :sym :name "s"}
{:kind :str :value "SELECT name FROM fns WHERE entity_id = ?"}
{:kind :sym :name "id"}
]}
; in
{:kind :if :children [
{:kind :sym :name "int"}
{:kind :set :children [
{:kind :sym :name "found"}
{:kind :table :keys ["kind" "value"] :children [
; "kind"
{:kind :str :value "int"}
; "value"
{:kind :sym :name "int.value"}
]}
]}
{:kind :sym :name "bool"}
{:kind :set :children [
{:kind :sym :name "found"}
{:kind :table :keys ["kind" "value"] :children [
; "kind"
{:kind :str :value "bool"}
; "value"
{:kind "not=" :children [
{:kind :int :value 0}
{:kind :sym :name "bool.value"}
]}
]}
]}
{:kind :sym :name "str"}
{:kind :set :children [
{:kind :sym :name "found"}
{:kind :table :keys ["kind" "value"] :children [
; "kind"
{:kind :str :value "str"}
; "value"
{:kind :sym :name "str.value"}
]}
]}
{:kind :sym :name "op"}
{:kind :set :children [
{:kind :sym :name "found"}
{:kind :table :keys ["kind"] :children [
; "kind"
{:kind :sym :name "op.operator"}
]}
]}
{:kind :sym :name "fun"}
{:kind :set :children [
{:kind :sym :name "found"}
{:kind :table :keys ["kind" "name"] :children [
; "kind"
{:kind :str :value "fn"}
; "name"
{:kind :sym :name "fun.name"}
]}
]}
{:kind :each :names ["_" "marker"] :children [
{:kind :call :children [
{:kind :sym :name "ipairs"}
{:kind :sym :name "markers"}
]}
{:kind :if :children [
{:kind :and :children [
{:kind "=" :children [
{:kind :nil}
{:kind :sym :name "found"}
]}
{:kind :call :children [
{:kind :sym :name "one"}
{:kind :sym :name "s"}
{:kind ".." :children [
{:kind :str :value "SELECT entity_id FROM "}
{:kind "." :children [
{:kind :sym :name "marker"}
{:kind :int :value 1}
]}
{:kind :str :value " WHERE entity_id = ?"}
]}
{:kind :sym :name "id"}
]}
]}
{:kind :set :children [
{:kind :sym :name "found"}
{:kind :table :keys ["kind"] :children [
; "kind"
{:kind "." :children [
{:kind :sym :name "marker"}
{:kind :int :value 2}
]}
]}
]}
]}
]}
]}
{:kind :if :children [
{:kind "=" :children [
{:kind :nil}
{:kind :sym :name "found"}
]}
{:kind :call :children [
{:kind :sym :name "fail"}
{:kind :if :children [
{:kind :call :children [
{:kind :sym :name "one"}
{:kind :sym :name "s"}
{:kind :str :value "SELECT id FROM entities WHERE id = ?"}
{:kind :sym :name "id"}
]}
{:kind ".." :children [
{:kind :str :value "no component: entity "}
{:kind :sym :name "id"}
{:kind :str :value " is not any kind of node"}
]}
{:kind ".." :children [
{:kind :str :value "entity not found: "}
{:kind :sym :name "id"}
]}
]}
]}
]}
{:kind :sym :name "found"}
]}
]}
{:kind :fn :name "count-ok?" :params ["kind" "children" "names"] :children [
{:kind :let :names ["c" "n"] :children [
; c
{:kind :length :children [
{:kind :sym :name "children"}
]}
; n
{:kind :length :children [
{:kind :sym :name "names"}
]}
; in
{:kind :if :children [
{:kind "=" :children [
{:kind :sym :name "kind"}
{:kind :str :value "if"}
]}
{:kind ">=" :children [
{:kind :sym :name "c"}
{:kind :int :value 2}
]}
{:kind "=" :children [
{:kind :sym :name "kind"}
{:kind :str :value "call"}
]}
{:kind ">=" :children [
{:kind :sym :name "c"}
{:kind :int :value 1}
]}
{:kind "=" :children [
{:kind :sym :name "kind"}
{:kind :str :value "length"}
]}
{:kind "=" :children [
{:kind :sym :name "c"}
{:kind :int :value 1}
]}
{:kind "=" :children [
{:kind :sym :name "kind"}
{:kind :str :value "sym"}
]}
{:kind "=" :children [
{:kind :sym :name "n"}
{:kind :int :value 1}
]}
{:kind "=" :children [
{:kind :sym :name "kind"}
{:kind :str :value "let"}
]}
{:kind :and :children [
{:kind ">=" :children [
{:kind :sym :name "n"}
{:kind :int :value 1}
]}
{:kind ">" :children [
{:kind :sym :name "c"}
{:kind :sym :name "n"}
]}
]}
{:kind "=" :children [
{:kind :sym :name "kind"}
{:kind :str :value "do"}
]}
{:kind ">=" :children [
{:kind :sym :name "c"}
{:kind :int :value 1}
]}
{:kind :or :children [
{:kind "=" :children [
{:kind :sym :name "kind"}
{:kind :str :value "local"}
]}
{:kind "=" :children [
{:kind :sym :name "kind"}
{:kind :str :value "var"}
]}
]}
{:kind :and :children [
{:kind "=" :children [
{:kind :sym :name "c"}
{:kind :int :value 1}
]}
{:kind "=" :children [
{:kind :sym :name "n"}
{:kind :int :value 1}
]}
]}
{:kind "=" :children [
{:kind :sym :name "kind"}
{:kind :str :value "set"}
]}
{:kind "=" :children [
{:kind :sym :name "c"}
{:kind :int :value 2}
]}
{:kind "=" :children [
{:kind :sym :name "kind"}
{:kind :str :value "each"}
]}
{:kind :and :children [
{:kind ">=" :children [
{:kind :sym :name "n"}
{:kind :int :value 1}
]}
{:kind ">=" :children [
{:kind :sym :name "c"}
{:kind :int :value 2}
]}
]}
{:kind "=" :children [
{:kind :sym :name "kind"}
{:kind :str :value "for"}
]}
{:kind :and :children [
{:kind "=" :children [
{:kind :sym :name "n"}
{:kind :int :value 1}
]}
{:kind ">=" :children [
{:kind :sym :name "c"}
{:kind :int :value 4}
]}
]}
{:kind "=" :children [
{:kind :sym :name "kind"}
{:kind :str :value "table"}
]}
{:kind "=" :children [
{:kind :sym :name "n"}
{:kind :sym :name "c"}
]}
{:kind "=" :children [
{:kind :sym :name "kind"}
{:kind :str :value "."}
]}
{:kind ">=" :children [
{:kind :sym :name "c"}
{:kind :int :value 2}
]}
{:kind :bool :value true}
]}
]}
]}
{:kind :fn :name "head" :params ["s" "id"] :children [
{:kind :let :names ["node" "kind" "children" "names"] :children [
; node
{:kind :call :children [
{:kind :sym :name "kind-of"}
{:kind :sym :name "s"}
{:kind :sym :name "id"}
]}
; kind
{:kind :sym :name "node.kind"}
; children
{:kind :call :children [
{:kind :sym :name "children-of"}
{:kind :sym :name "s"}
{:kind :sym :name "id"}
]}
; names
{:kind :call :children [
{:kind :sym :name "names-of"}
{:kind :sym :name "s"}
{:kind :sym :name "id"}
]}
; in
{:kind :if :children [
{:kind :not :children [
{:kind :call :children [
{:kind :sym :name "count-ok?"}
{:kind :sym :name "kind"}
{:kind :sym :name "children"}
{:kind :sym :name "names"}
]}
]}
{:kind :call :children [
{:kind :sym :name "fail"}
{:kind ".." :children [
{:kind :str :value "malformed node: entity "}
{:kind :sym :name "id"}
{:kind :str :value " has the wrong number of children or names for its kind"}
]}
]}
]}
{:kind :set :children [
{:kind :sym :name "node.id"}
{:kind :sym :name "id"}
]}
{:kind :if :children [
{:kind :or :children [
{:kind "=" :children [
{:kind :sym :name "kind"}
{:kind :str :value "sym"}
]}
{:kind "=" :children [
{:kind :sym :name "kind"}
{:kind :str :value "local"}
]}
{:kind "=" :children [
{:kind :sym :name "kind"}
{:kind :str :value "var"}
]}
{:kind "=" :children [
{:kind :sym :name "kind"}
{:kind :str :value "for"}
]}
]}
{:kind :set :children [
{:kind :sym :name "node.name"}
{:kind "." :children [
{:kind :sym :name "names"}
{:kind :int :value 1}
]}
]}
{:kind "=" :children [
{:kind :sym :name "kind"}
{:kind :str :value "fn"}
]}
{:kind :set :children [
{:kind :sym :name "node.params"}
{:kind :sym :name "names"}
]}
{:kind :or :children [
{:kind "=" :children [
{:kind :sym :name "kind"}
{:kind :str :value "let"}
]}
{:kind "=" :children [
{:kind :sym :name "kind"}
{:kind :str :value "each"}
]}
]}
{:kind :set :children [
{:kind :sym :name "node.names"}
{:kind :sym :name "names"}
]}
{:kind "=" :children [
{:kind :sym :name "kind"}
{:kind :str :value "table"}
]}
{:kind :set :children [
{:kind :sym :name "node.keys"}
{:kind :sym :name "names"}
]}
]}
{:kind :table :keys ["node" "children"] :children [
; "node"
{:kind :sym :name "node"}
; "children"
{:kind :sym :name "children"}
]}
]}
]}
{:kind :fn :name "leaf?" :params ["kind"] :children [
{:kind :or :children [
{:kind "=" :children [
{:kind :sym :name "kind"}
{:kind :str :value "int"}
]}
{:kind "=" :children [
{:kind :sym :name "kind"}
{:kind :str :value "bool"}
]}
{:kind "=" :children [
{:kind :sym :name "kind"}
{:kind :str :value "str"}
]}
{:kind "=" :children [
{:kind :sym :name "kind"}
{:kind :str :value "nil"}
]}
{:kind "=" :children [
{:kind :sym :name "kind"}
{:kind :str :value "sym"}
]}
]}
]}
{:kind :var :name "load" :children [
{:kind :nil}
]}
{:kind :set :children [
{:kind :sym :name "load"}
{:kind :fn :params ["s" "id"] :children [
{:kind :let :names ["found" "node"] :children [
; found
{:kind :call :children [
{:kind :sym :name "head"}
{:kind :sym :name "s"}
{:kind :sym :name "id"}
]}
; node
{:kind :sym :name "found.node"}
; in
{:kind :if :children [
{:kind :not :children [
{:kind :call :children [
{:kind :sym :name "leaf?"}
{:kind :sym :name "node.kind"}
]}
]}
{:kind :let :names ["children"] :children [
; children
{:kind :list :children []}
; in
{:kind :each :names ["_" "child"] :children [
{:kind :call :children [
{:kind :sym :name "ipairs"}
{:kind :sym :name "found.children"}
]}
{:kind :call :children [
{:kind :sym :name "table.insert"}
{:kind :sym :name "children"}
{:kind :call :children [
{:kind :sym :name "load"}
{:kind :sym :name "s"}
{:kind :sym :name "child"}
]}
]}
]}
{:kind :set :children [
{:kind :sym :name "node.children"}
{:kind :sym :name "children"}
]}
]}
]}
{:kind :sym :name "node"}
]}
]}
]}
{:kind :fn :name "parents" :params ["s" "id"] :children [
{:kind :call :children [
{:kind :sym :name "head"}
{:kind :sym :name "s"}
{:kind :sym :name "id"}
]}
{:kind :let :names ["out"] :children [
; out
{:kind :list :children []}
; in
{:kind :each :names ["_" "row"] :children [
{:kind :call :children [
{:kind :sym :name "ipairs"}
{:kind :call :children [
{:kind :sym :name "query"}
{:kind :sym :name "s"}
{:kind :str :value "SELECT parent_id, position FROM children WHERE child_id = ? ORDER BY parent_id, position"}
{:kind :sym :name "id"}
]}
]}
{:kind :call :children [
{:kind :sym :name "table.insert"}
{:kind :sym :name "out"}
{:kind :list :children [
{:kind :sym :name "row.parent_id"}
{:kind "+" :children [
{:kind :sym :name "row.position"}
{:kind :int :value 1}
]}
]}
]}
]}
{:kind :sym :name "out"}
]}
]}
{:kind :local :name "max-paths" :children [
{:kind :int :value 20}
]}
{:kind :fn :name "chains" :params ["s" "id"] :children [
{:kind :call :children [
{:kind :sym :name "head"}
{:kind :sym :name "s"}
{:kind :sym :name "id"}
]}
{:kind :var :name "more" :children [
{:kind :bool :value false}
]}
{:kind :var :name "walk" :children [
{:kind :nil}
]}
{:kind :let :names ["done"] :children [
; done
{:kind :list :children []}
; in
{:kind :set :children [
{:kind :sym :name "walk"}
{:kind :fn :params ["chain"] :children [
{:kind :if :children [
{:kind :not :children [
{:kind :sym :name "more"}
]}
{:kind :let :names ["top" "ups"] :children [
; top
{:kind "." :children [
{:kind "." :children [
{:kind :sym :name "chain"}
{:kind :length :children [
{:kind :sym :name "chain"}
]}
]}
{:kind :int :value 1}
]}
; ups
{:kind :call :children [
{:kind :sym :name "parents"}
{:kind :sym :name "s"}
{:kind :sym :name "top"}
]}
; in
{:kind :if :children [
{:kind "=" :children [
{:kind :int :value 0}
{:kind :length :children [
{:kind :sym :name "ups"}
]}
]}
{:kind :if :children [
{:kind "=" :children [
{:kind :sym :name "max-paths"}
{:kind :length :children [
{:kind :sym :name "done"}
]}
]}
{:kind :set :children [
{:kind :sym :name "more"}
{:kind :bool :value true}
]}
{:kind :call :children [
{:kind :sym :name "table.insert"}
{:kind :sym :name "done"}
{:kind :sym :name "chain"}
]}
]}
{:kind :each :names ["_" "up"] :children [
{:kind :call :children [
{:kind :sym :name "ipairs"}
{:kind :sym :name "ups"}
]}
{:kind :let :names ["next-chain"] :children [
; next-chain
{:kind :list :children []}
; in
{:kind :each :names ["_" "entry"] :children [
{:kind :call :children [
{:kind :sym :name "ipairs"}
{:kind :sym :name "chain"}
]}
{:kind :call :children [
{:kind :sym :name "table.insert"}
{:kind :sym :name "next-chain"}
{:kind :list :children [
{:kind "." :children [
{:kind :sym :name "entry"}
{:kind :int :value 1}
]}
{:kind "." :children [
{:kind :sym :name "entry"}
{:kind :int :value 2}
]}
]}
]}
]}
{:kind :let :names ["last"] :children [
; last
{:kind "." :children [
{:kind :sym :name "next-chain"}
{:kind :length :children [
{:kind :sym :name "next-chain"}
]}
]}
; in
{:kind :set :children [
{:kind "." :children [
{:kind :sym :name "last"}
{:kind :int :value 2}
]}
{:kind "." :children [
{:kind :sym :name "up"}
{:kind :int :value 2}
]}
]}
]}
{:kind :call :children [
{:kind :sym :name "table.insert"}
{:kind :sym :name "next-chain"}
{:kind :list :children [
{:kind "." :children [
{:kind :sym :name "up"}
{:kind :int :value 1}
]}
]}
]}
{:kind :call :children [
{:kind :sym :name "walk"}
{:kind :sym :name "next-chain"}
]}
]}
]}
]}
]}
]}
]}
]}
{:kind :call :children [
{:kind :sym :name "walk"}
{:kind :list :children [
{:kind :list :children [
{:kind :sym :name "id"}
]}
]}
]}
{:kind :let :names ["out"] :children [
; out
{:kind :list :children []}
; in
{:kind :each :names ["_" "chain"] :children [
{:kind :call :children [
{:kind :sym :name "ipairs"}
{:kind :sym :name "done"}
]}
{:kind :let :names ["heads"] :children [
; heads
{:kind :list :children []}
; in
{:kind :for :name "i" :children [
{:kind :length :children [
{:kind :sym :name "chain"}
]}
{:kind :int :value 1}
{:kind :int :value -1}
{:kind :let :names ["node" "below"] :children [
; node
{:kind "." :children [
{:kind :call :children [
{:kind :sym :name "head"}
{:kind :sym :name "s"}
{:kind "." :children [
{:kind "." :children [
{:kind :sym :name "chain"}
{:kind :sym :name "i"}
]}
{:kind :int :value 1}
]}
]}
{:kind :str :value "node"}
]}
; below
{:kind "." :children [
{:kind :sym :name "chain"}
{:kind :- :children [
{:kind :sym :name "i"}
{:kind :int :value 1}
]}
]}
; in
{:kind :if :children [
{:kind :sym :name "below"}
{:kind :set :children [
{:kind :sym :name "node.position"}
{:kind "." :children [
{:kind :sym :name "below"}
{:kind :int :value 2}
]}
]}
]}
{:kind :call :children [
{:kind :sym :name "table.insert"}
{:kind :sym :name "heads"}
{:kind :sym :name "node"}
]}
]}
]}
{:kind :call :children [
{:kind :sym :name "table.insert"}
{:kind :sym :name "out"}
{:kind :sym :name "heads"}
]}
]}
]}
{:kind :table :keys ["chains" "more" "limit"] :children [
; "chains"
{:kind :sym :name "out"}
; "more"
{:kind :sym :name "more"}
; "limit"
{:kind :sym :name "max-paths"}
]}
]}
]}
]}
{:kind :fn :name "refs" :params ["s" "ids"] :children [
{:kind :let :names ["out"] :children [
; out
{:kind :list :children []}
; in
{:kind :each :names ["_" "id"] :children [
{:kind :call :children [
{:kind :sym :name "ipairs"}
{:kind :sym :name "ids"}
]}
{:kind :if :children [
{:kind "=" :children [
{:kind :nil}
{:kind :call :children [
{:kind :sym :name "one"}
{:kind :sym :name "s"}
{:kind :str :value "SELECT id FROM entities WHERE id = ?"}
{:kind :sym :name "id"}
]}
]}
{:kind :call :children [
{:kind :sym :name "fail"}
{:kind ".." :children [
{:kind :str :value "nonexistent child entity: "}
{:kind :sym :name "id"}
]}
]}
]}
{:kind :call :children [
{:kind :sym :name "table.insert"}
{:kind :sym :name "out"}
{:kind :table :keys ["id" "kind"] :children [
; "id"
{:kind :sym :name "id"}
; "kind"
{:kind "." :children [
{:kind :call :children [
{:kind :sym :name "kind-of"}
{:kind :sym :name "s"}
{:kind :sym :name "id"}
]}
{:kind :str :value "kind"}
]}
]}
]}
]}
{:kind :sym :name "out"}
]}
]}
{:kind :fn :name "write" :params ["s" "sql" "row"] :children [
{:kind :let :names ["stmt"] :children [
; stmt
{:kind :call :children [
{:kind :sym :name "s.prepare"}
{:kind :sym :name "s"}
{:kind :sym :name "sql"}
]}
; in
{:kind :if :children [
{:kind "=" :children [
{:kind :nil}
{:kind :sym :name "stmt"}
]}
{:kind :call :children [
{:kind :sym :name "fail"}
{:kind ".." :children [
{:kind :str :value "couldn't write the store: "}
{:kind :call :children [
{:kind :sym :name "s.errmsg"}
{:kind :sym :name "s"}
]}
]}
]}
]}
{:kind :for :name "i" :children [
{:kind :int :value 1}
{:kind :call :children [
{:kind :sym :name "stmt.bind_parameter_count"}
{:kind :sym :name "stmt"}
]}
{:kind :int :value 1}
{:kind :call :children [
{:kind :sym :name "stmt.bind"}
{:kind :sym :name "stmt"}
{:kind :sym :name "i"}
{:kind "." :children [
{:kind :sym :name "row"}
{:kind :sym :name "i"}
]}
]}
]}
{:kind :let :names ["code" "message"] :children [
; code
{:kind :call :children [
{:kind :sym :name "stmt.step"}
{:kind :sym :name "stmt"}
]}
; message
{:kind :call :children [
{:kind :sym :name "s.errmsg"}
{:kind :sym :name "s"}
]}
; in
{:kind :call :children [
{:kind :sym :name "stmt.finalize"}
{:kind :sym :name "stmt"}
]}
{:kind :if :children [
{:kind "not=" :children [
{:kind :sym :name "code"}
{:kind :sym :name "sqlite.DONE"}
]}
{:kind :call :children [
{:kind :sym :name "fail"}
{:kind ".." :children [
{:kind :str :value "couldn't write the store: "}
{:kind :sym :name "message"}
]}
]}
]}
]}
]}
]}
{:kind :fn :name "names-for" :params ["node"] :children [
{:kind :let :names ["kind"] :children [
; kind
{:kind :sym :name "node.kind"}
; in
{:kind :if :children [
{:kind :or :children [
{:kind "=" :children [
{:kind :sym :name "kind"}
{:kind :str :value "sym"}
]}
{:kind "=" :children [
{:kind :sym :name "kind"}
{:kind :str :value "local"}
]}
{:kind "=" :children [
{:kind :sym :name "kind"}
{:kind :str :value "var"}
]}
{:kind "=" :children [
{:kind :sym :name "kind"}
{:kind :str :value "for"}
]}
]}
{:kind :list :children [
{:kind :sym :name "node.name"}
]}
{:kind "=" :children [
{:kind :sym :name "kind"}
{:kind :str :value "fn"}
]}
{:kind :sym :name "node.params"}
{:kind :or :children [
{:kind "=" :children [
{:kind :sym :name "kind"}
{:kind :str :value "let"}
]}
{:kind "=" :children [
{:kind :sym :name "kind"}
{:kind :str :value "each"}
]}
]}
{:kind :sym :name "node.names"}
{:kind "=" :children [
{:kind :sym :name "kind"}
{:kind :str :value "table"}
]}
{:kind :sym :name "node.keys"}
{:kind :list :children []}
]}
]}
]}
{:kind :fn :name "marker-table" :params ["kind"] :children [
{:kind :var :name "found" :children [
{:kind :nil}
]}
{:kind :each :names ["_" "marker"] :children [
{:kind :call :children [
{:kind :sym :name "ipairs"}
{:kind :sym :name "markers"}
]}
{:kind :if :children [
{:kind "=" :children [
{:kind :sym :name "kind"}
{:kind "." :children [
{:kind :sym :name "marker"}
{:kind :int :value 2}
]}
]}
{:kind :set :children [
{:kind :sym :name "found"}
{:kind "." :children [
{:kind :sym :name "marker"}
{:kind :int :value 1}
]}
]}
]}
]}
{:kind :sym :name "found"}
]}
{:kind :fn :name "insert-row" :params ["s" "node" "ids"] :children [
{:kind :call :children [
{:kind :sym :name "write"}
{:kind :sym :name "s"}
{:kind :str :value "INSERT INTO entities DEFAULT VALUES"}
{:kind :list :children []}
]}
{:kind :let :names ["id" "kind" "marker"] :children [
; id
{:kind :call :children [
{:kind :sym :name "s.last_insert_rowid"}
{:kind :sym :name "s"}
]}
; kind
{:kind :sym :name "node.kind"}
; marker
{:kind :call :children [
{:kind :sym :name "marker-table"}
{:kind :sym :name "kind"}
]}
; in
{:kind :if :children [
{:kind "=" :children [
{:kind :sym :name "kind"}
{:kind :str :value "int"}
]}
{:kind :call :children [
{:kind :sym :name "write"}
{:kind :sym :name "s"}
{:kind :str :value "INSERT INTO literals (entity_id, value) VALUES (?, ?)"}
{:kind :list :children [
{:kind :sym :name "id"}
{:kind :sym :name "node.value"}
]}
]}
{:kind "=" :children [
{:kind :sym :name "kind"}
{:kind :str :value "bool"}
]}
{:kind :call :children [
{:kind :sym :name "write"}
{:kind :sym :name "s"}
{:kind :str :value "INSERT INTO booleans (entity_id, value) VALUES (?, ?)"}
{:kind :list :children [
{:kind :sym :name "id"}
{:kind :if :children [
{:kind :sym :name "node.value"}
{:kind :int :value 1}
{:kind :int :value 0}
]}
]}
]}
{:kind "=" :children [
{:kind :sym :name "kind"}
{:kind :str :value "str"}
]}
{:kind :call :children [
{:kind :sym :name "write"}
{:kind :sym :name "s"}
{:kind :str :value "INSERT INTO strings (entity_id, value) VALUES (?, ?)"}
{:kind :list :children [
{:kind :sym :name "id"}
{:kind :sym :name "node.value"}
]}
]}
{:kind "=" :children [
{:kind :sym :name "kind"}
{:kind :str :value "fn"}
]}
{:kind :call :children [
{:kind :sym :name "write"}
{:kind :sym :name "s"}
{:kind :str :value "INSERT INTO fns (entity_id, name) VALUES (?, ?)"}
{:kind :list :children [
{:kind :sym :name "id"}
{:kind :sym :name "node.name"}
]}
]}
{:kind :sym :name "marker"}
{:kind :call :children [
{:kind :sym :name "write"}
{:kind :sym :name "s"}
{:kind ".." :children [
{:kind :str :value "INSERT INTO "}
{:kind :sym :name "marker"}
{:kind :str :value " (entity_id) VALUES (?)"}
]}
{:kind :list :children [
{:kind :sym :name "id"}
]}
]}
{:kind :call :children [
{:kind :sym :name "write"}
{:kind :sym :name "s"}
{:kind :str :value "INSERT INTO operators (entity_id, operator) VALUES (?, ?)"}
{:kind :list :children [
{:kind :sym :name "id"}
{:kind :sym :name "kind"}
]}
]}
]}
{:kind :each :names ["i" "child"] :children [
{:kind :call :children [
{:kind :sym :name "ipairs"}
{:kind :sym :name "ids"}
]}
{:kind :call :children [
{:kind :sym :name "write"}
{:kind :sym :name "s"}
{:kind :str :value "INSERT INTO children (parent_id, child_id, position) VALUES (?, ?, ?)"}
{:kind :list :children [
{:kind :sym :name "id"}
{:kind :sym :name "child"}
{:kind :- :children [
{:kind :sym :name "i"}
{:kind :int :value 1}
]}
]}
]}
]}
{:kind :each :names ["i" "name"] :children [
{:kind :call :children [
{:kind :sym :name "ipairs"}
{:kind :call :children [
{:kind :sym :name "names-for"}
{:kind :sym :name "node"}
]}
]}
{:kind :call :children [
{:kind :sym :name "write"}
{:kind :sym :name "s"}
{:kind :str :value "INSERT INTO names (entity_id, position, name) VALUES (?, ?, ?)"}
{:kind :list :children [
{:kind :sym :name "id"}
{:kind :- :children [
{:kind :sym :name "i"}
{:kind :int :value 1}
]}
{:kind :sym :name "name"}
]}
]}
]}
{:kind :sym :name "id"}
]}
]}
{:kind :fn :name "insert-node" :params ["s" "node"] :children [
{:kind :if :children [
{:kind :sym :name "node.id"}
{:kind :sym :name "node.id"}
{:kind :let :names ["ids"] :children [
; ids
{:kind :list :children []}
; in
{:kind :each :names ["_" "child"] :children [
{:kind :call :children [
{:kind :sym :name "ipairs"}
{:kind :or :children [
{:kind :sym :name "node.children"}
{:kind :list :children []}
]}
]}
{:kind :call :children [
{:kind :sym :name "table.insert"}
{:kind :sym :name "ids"}
{:kind :call :children [
{:kind :sym :name "insert-node"}
{:kind :sym :name "s"}
{:kind :sym :name "child"}
]}
]}
]}
{:kind :call :children [
{:kind :sym :name "insert-row"}
{:kind :sym :name "s"}
{:kind :sym :name "node"}
{:kind :sym :name "ids"}
]}
]}
]}
]}
{:kind :fn :name "insert" :params ["s" "tree"] :children [
{:kind :call :children [
{:kind :sym :name "write"}
{:kind :sym :name "s"}
{:kind :str :value "BEGIN"}
{:kind :list :children []}
]}
{:kind :let :names ["outcome"] :children [
; outcome
{:kind :list :children [
{:kind :call :children [
{:kind :sym :name "pcall"}
{:kind :sym :name "insert-node"}
{:kind :sym :name "s"}
{:kind :sym :name "tree"}
]}
]}
; in
{:kind :if :children [
{:kind "." :children [
{:kind :sym :name "outcome"}
{:kind :int :value 1}
]}
{:kind :do :children [
{:kind :call :children [
{:kind :sym :name "write"}
{:kind :sym :name "s"}
{:kind :str :value "COMMIT"}
{:kind :list :children []}
]}
{:kind "." :children [
{:kind :sym :name "outcome"}
{:kind :int :value 2}
]}
]}
{:kind :do :children [
{:kind :call :children [
{:kind :sym :name "s.exec"}
{:kind :sym :name "s"}
{:kind :str :value "ROLLBACK"}
]}
{:kind :call :children [
{:kind :sym :name "error"}
{:kind "." :children [
{:kind :sym :name "outcome"}
{:kind :int :value 2}
]}
{:kind :int :value 0}
]}
]}
]}
]}
]}
{:kind :fn :name "node" :params ["s" "id"] :children [
{:kind :let :names ["found" "out"] :children [
; found
{:kind :call :children [
{:kind :sym :name "head"}
{:kind :sym :name "s"}
{:kind :sym :name "id"}
]}
; out
{:kind :sym :name "found.node"}
; in
{:kind :if :children [
{:kind :not :children [
{:kind :call :children [
{:kind :sym :name "leaf?"}
{:kind :sym :name "out.kind"}
]}
]}
{:kind :set :children [
{:kind :sym :name "out.children"}
{:kind :call :children [
{:kind :sym :name "refs"}
{:kind :sym :name "s"}
{:kind :sym :name "found.children"}
]}
]}
]}
{:kind :sym :name "out"}
]}
]}
{:kind :fn :name "within?" :params ["s" "root" "id"] :children [
{:kind :let :names ["stmt"] :children [
; stmt
{:kind :call :children [
{:kind :sym :name "s.prepare"}
{:kind :sym :name "s"}
{:kind :str :value "WITH RECURSIVE subtree(id) AS (SELECT ? UNION SELECT child_id FROM children JOIN subtree ON parent_id = subtree.id) SELECT id FROM subtree WHERE id = ?"}
]}
; in
{:kind :call :children [
{:kind :sym :name "stmt.bind_values"}
{:kind :sym :name "stmt"}
{:kind :sym :name "root"}
{:kind :sym :name "id"}
]}
{:kind :var :name "found" :children [
{:kind :bool :value false}
]}
{:kind :each :names ["row"] :children [
{:kind :call :children [
{:kind :sym :name "stmt.nrows"}
{:kind :sym :name "stmt"}
]}
{:kind :set :children [
{:kind :sym :name "found"}
{:kind :bool :value true}
]}
]}
{:kind :call :children [
{:kind :sym :name "stmt.finalize"}
{:kind :sym :name "stmt"}
]}
{:kind :sym :name "found"}
]}
]}
{:kind :fn :name "update-row" :params ["s" "node"] :children [
{:kind :let :names ["id" "kind"] :children [
; id
{:kind :sym :name "node.id"}
; kind
{:kind :sym :name "node.kind"}
; in
{:kind :if :children [
{:kind "=" :children [
{:kind :sym :name "kind"}
{:kind :str :value "int"}
]}
{:kind :call :children [
{:kind :sym :name "write"}
{:kind :sym :name "s"}
{:kind :str :value "UPDATE literals SET value = ? WHERE entity_id = ?"}
{:kind :list :children [
{:kind :sym :name "node.value"}
{:kind :sym :name "id"}
]}
]}
{:kind "=" :children [
{:kind :sym :name "kind"}
{:kind :str :value "bool"}
]}
{:kind :call :children [
{:kind :sym :name "write"}
{:kind :sym :name "s"}
{:kind :str :value "UPDATE booleans SET value = ? WHERE entity_id = ?"}
{:kind :list :children [
{:kind :if :children [
{:kind :sym :name "node.value"}
{:kind :int :value 1}
{:kind :int :value 0}
]}
{:kind :sym :name "id"}
]}
]}
{:kind "=" :children [
{:kind :sym :name "kind"}
{:kind :str :value "str"}
]}
{:kind :call :children [
{:kind :sym :name "write"}
{:kind :sym :name "s"}
{:kind :str :value "UPDATE strings SET value = ? WHERE entity_id = ?"}
{:kind :list :children [
{:kind :sym :name "node.value"}
{:kind :sym :name "id"}
]}
]}
{:kind "=" :children [
{:kind :sym :name "kind"}
{:kind :str :value "fn"}
]}
{:kind :call :children [
{:kind :sym :name "write"}
{:kind :sym :name "s"}
{:kind :str :value "UPDATE fns SET name = ? WHERE entity_id = ?"}
{:kind :list :children [
{:kind :sym :name "node.name"}
{:kind :sym :name "id"}
]}
]}
{:kind "=" :children [
{:kind :nil}
{:kind :call :children [
{:kind :sym :name "marker-table"}
{:kind :sym :name "kind"}
]}
]}
{:kind :call :children [
{:kind :sym :name "write"}
{:kind :sym :name "s"}
{:kind :str :value "UPDATE operators SET operator = ? WHERE entity_id = ?"}
{:kind :list :children [
{:kind :sym :name "kind"}
{:kind :sym :name "id"}
]}
]}
]}
{:kind :call :children [
{:kind :sym :name "write"}
{:kind :sym :name "s"}
{:kind :str :value "DELETE FROM children WHERE parent_id = ?"}
{:kind :list :children [
{:kind :sym :name "id"}
]}
]}
{:kind :each :names ["i" "child"] :children [
{:kind :call :children [
{:kind :sym :name "ipairs"}
{:kind :or :children [
{:kind :sym :name "node.children"}
{:kind :list :children []}
]}
]}
{:kind :call :children [
{:kind :sym :name "write"}
{:kind :sym :name "s"}
{:kind :str :value "INSERT INTO children (parent_id, child_id, position) VALUES (?, ?, ?)"}
{:kind :list :children [
{:kind :sym :name "id"}
{:kind :sym :name "child.id"}
{:kind :- :children [
{:kind :sym :name "i"}
{:kind :int :value 1}
]}
]}
]}
]}
{:kind :call :children [
{:kind :sym :name "write"}
{:kind :sym :name "s"}
{:kind :str :value "DELETE FROM names WHERE entity_id = ?"}
{:kind :list :children [
{:kind :sym :name "id"}
]}
]}
{:kind :each :names ["i" "name"] :children [
{:kind :call :children [
{:kind :sym :name "ipairs"}
{:kind :call :children [
{:kind :sym :name "names-for"}
{:kind :sym :name "node"}
]}
]}
{:kind :call :children [
{:kind :sym :name "write"}
{:kind :sym :name "s"}
{:kind :str :value "INSERT INTO names (entity_id, position, name) VALUES (?, ?, ?)"}
{:kind :list :children [
{:kind :sym :name "id"}
{:kind :- :children [
{:kind :sym :name "i"}
{:kind :int :value 1}
]}
{:kind :sym :name "name"}
]}
]}
]}
]}
]}
{:kind :fn :name "update" :params ["s" "nodes"] :children [
{:kind :call :children [
{:kind :sym :name "write"}
{:kind :sym :name "s"}
{:kind :str :value "BEGIN"}
{:kind :list :children []}
]}
{:kind :let :names ["outcome"] :children [
; outcome
{:kind :list :children [
{:kind :call :children [
{:kind :sym :name "pcall"}
{:kind :fn :params [] :children [
{:kind :each :names ["_" "n"] :children [
{:kind :call :children [
{:kind :sym :name "ipairs"}
{:kind :sym :name "nodes"}
]}
{:kind :call :children [
{:kind :sym :name "update-row"}
{:kind :sym :name "s"}
{:kind :sym :name "n"}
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
{:kind :sym :name "write"}
{:kind :sym :name "s"}
{:kind :str :value "COMMIT"}
{:kind :list :children []}
]}
{:kind :do :children [
{:kind :call :children [
{:kind :sym :name "s.exec"}
{:kind :sym :name "s"}
{:kind :str :value "ROLLBACK"}
]}
{:kind :call :children [
{:kind :sym :name "error"}
{:kind "." :children [
{:kind :sym :name "outcome"}
{:kind :int :value 2}
]}
{:kind :int :value 0}
]}
]}
]}
]}
]}
{:kind :table :keys ["open" "load" "parents" "chains" "refs" "insert" "node" "within?" "update"] :children [
; "open"
{:kind :sym :name "open"}
; "load"
{:kind :sym :name "load"}
; "parents"
{:kind :sym :name "parents"}
; "chains"
{:kind :sym :name "chains"}
; "refs"
{:kind :sym :name "refs"}
; "insert"
{:kind :sym :name "insert"}
; "node"
{:kind :sym :name "node"}
; "within?"
{:kind :sym :name "within?"}
; "update"
{:kind :sym :name "update"}
]}
]}
