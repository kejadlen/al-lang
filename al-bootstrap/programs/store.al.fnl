{:kind :do
 :children [{:kind :local
             :name "sqlite"
             :children [{:kind :call
                         :children [{:kind :sym :name "require"}
                                    {:kind :str :value "lsqlite3"}]}]}
            {:kind :local
             :name "schema"
             :children [{:kind :str
                         :value "PRAGMA foreign_keys = ON;\n\nBEGIN;\n\nCREATE TABLE IF NOT EXISTS nodes (\n    id INTEGER PRIMARY KEY AUTOINCREMENT,\n    kind TEXT NOT NULL CHECK(kind IN ('int', 'bool', 'str', 'nil', 'sym', 'if', 'call', 'list', 'length', 'fn', 'let', 'do', 'local', 'var', 'set', 'each', 'for', 'while', 'table', '.', '+', '-', '*', '/', '//', '%', '..', '=', 'not=', '<', '>', '<=', '>=', 'and', 'or', 'not', 'band', 'bor', 'bxor', 'bnot', 'lshift', 'rshift')),\n    value CHECK(CASE kind\n        WHEN 'int' THEN typeof(value) = 'integer'\n        WHEN 'bool' THEN value IN (0, 1)\n        WHEN 'str' THEN typeof(value) = 'text'\n        ELSE value IS NULL END),\n    name TEXT CHECK(CASE\n        WHEN kind IN ('sym', 'local', 'var', 'for') THEN name IS NOT NULL\n        WHEN kind = 'fn' THEN 1\n        ELSE name IS NULL END)\n);\n\nCREATE TABLE IF NOT EXISTS children (\n    parent_id INTEGER NOT NULL REFERENCES nodes(id),\n    child_id INTEGER NOT NULL REFERENCES nodes(id),\n    position INTEGER NOT NULL,\n    UNIQUE(parent_id, position)\n);\n\nCREATE TABLE IF NOT EXISTS names (\n    node_id INTEGER NOT NULL REFERENCES nodes(id),\n    position INTEGER NOT NULL,\n    name TEXT NOT NULL,\n    UNIQUE(node_id, position)\n);\n\nCOMMIT;"}]}
            {:kind :fn
             :name "fail"
             :params ["message"]
             :children [{:kind :call
                         :children [{:kind :sym :name "error"}
                                    {:kind :sym :name "message"}
                                    {:kind :int :value 0}]}]}
            {:kind :fn
             :name "query"
             :params ["s" "sql" "id"]
             :children [{:kind :let
                         :names ["stmt" "rows"]
                         :children [; stmt
                                    {:kind :call
                                     :children [{:kind :sym :name "s.prepare"}
                                                {:kind :sym :name "s"}
                                                {:kind :sym :name "sql"}]}
                                    ; rows
                                    {:kind :list :children []}
                                    ; in
                                    {:kind :if
                                     :children [{:kind "="
                                                 :children [{:kind :nil}
                                                            {:kind :sym
                                                             :name "stmt"}]}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "fail"}
                                                            {:kind ".."
                                                             :children [{:kind :str
                                                                         :value "couldn't read the store: "}
                                                                        {:kind :call
                                                                         :children [{:kind :sym
                                                                                     :name "s.errmsg"}
                                                                                    {:kind :sym
                                                                                     :name "s"}]}]}]}]}
                                    {:kind :call
                                     :children [{:kind :sym
                                                 :name "stmt.bind_values"}
                                                {:kind :sym :name "stmt"}
                                                {:kind :sym :name "id"}]}
                                    {:kind :each
                                     :names ["row"]
                                     :children [{:kind :call
                                                 :children [{:kind :sym
                                                             :name "stmt.nrows"}
                                                            {:kind :sym
                                                             :name "stmt"}]}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "table.insert"}
                                                            {:kind :sym
                                                             :name "rows"}
                                                            {:kind :sym
                                                             :name "row"}]}]}
                                    {:kind :call
                                     :children [{:kind :sym
                                                 :name "stmt.finalize"}
                                                {:kind :sym :name "stmt"}]}
                                    {:kind :sym :name "rows"}]}]}
            {:kind :fn
             :name "column"
             :params ["rows" "key"]
             :children [{:kind :let
                         :names ["out"]
                         :children [; out
                                    {:kind :list :children []}
                                    ; in
                                    {:kind :each
                                     :names ["_" "row"]
                                     :children [{:kind :call
                                                 :children [{:kind :sym
                                                             :name "ipairs"}
                                                            {:kind :sym
                                                             :name "rows"}]}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "table.insert"}
                                                            {:kind :sym
                                                             :name "out"}
                                                            {:kind "."
                                                             :children [{:kind :sym
                                                                         :name "row"}
                                                                        {:kind :sym
                                                                         :name "key"}]}]}]}
                                    {:kind :sym :name "out"}]}]}
            {:kind :fn
             :name "open"
             :params ["path"]
             :children [{:kind :let
                         :names ["s"]
                         :children [; s
                                    {:kind :call
                                     :children [{:kind :sym
                                                 :name "sqlite.open"}
                                                {:kind :sym :name "path"}]}
                                    ; in
                                    {:kind :if
                                     :children [{:kind "="
                                                 :children [{:kind :nil}
                                                            {:kind :sym
                                                             :name "s"}]}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "fail"}
                                                            {:kind ".."
                                                             :children [{:kind :str
                                                                         :value "couldn't open "}
                                                                        {:kind :sym
                                                                         :name "path"}]}]}]}
                                    {:kind :if
                                     :children [{:kind "not="
                                                 :children [{:kind :int
                                                             :value 0}
                                                            {:kind :call
                                                             :children [{:kind :sym
                                                                         :name "s.exec"}
                                                                        {:kind :sym
                                                                         :name "s"}
                                                                        {:kind :sym
                                                                         :name "schema"}]}]}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "fail"}
                                                            {:kind ".."
                                                             :children [{:kind :str
                                                                         :value "couldn't open "}
                                                                        {:kind :sym
                                                                         :name "path"}
                                                                        {:kind :str
                                                                         :value ": "}
                                                                        {:kind :call
                                                                         :children [{:kind :sym
                                                                                     :name "s.errmsg"}
                                                                                    {:kind :sym
                                                                                     :name "s"}]}]}]}]}
                                    {:kind :sym :name "s"}]}]}
            {:kind :fn
             :name "one"
             :params ["s" "sql" "id"]
             :children [{:kind "."
                         :children [{:kind :call
                                     :children [{:kind :sym :name "query"}
                                                {:kind :sym :name "s"}
                                                {:kind :sym :name "sql"}
                                                {:kind :sym :name "id"}]}
                                    {:kind :int :value 1}]}]}
            {:kind :fn
             :name "children-of"
             :params ["s" "id"]
             :children [{:kind :call
                         :children [{:kind :sym :name "column"}
                                    {:kind :call
                                     :children [{:kind :sym :name "query"}
                                                {:kind :sym :name "s"}
                                                {:kind :str
                                                 :value "SELECT child_id FROM children WHERE parent_id = ? ORDER BY position"}
                                                {:kind :sym :name "id"}]}
                                    {:kind :str :value "child_id"}]}]}
            {:kind :fn
             :name "names-of"
             :params ["s" "id"]
             :children [{:kind :call
                         :children [{:kind :sym :name "column"}
                                    {:kind :call
                                     :children [{:kind :sym :name "query"}
                                                {:kind :sym :name "s"}
                                                {:kind :str
                                                 :value "SELECT name FROM names WHERE node_id = ? ORDER BY position"}
                                                {:kind :sym :name "id"}]}
                                    {:kind :str :value "name"}]}]}
            {:kind :fn
             :name "kind-of"
             :params ["s" "id"]
             :children [{:kind :let
                         :names ["row"]
                         :children [; row
                                    {:kind :call
                                     :children [{:kind :sym :name "one"}
                                                {:kind :sym :name "s"}
                                                {:kind :str
                                                 :value "SELECT kind, value, name FROM nodes WHERE id = ?"}
                                                {:kind :sym :name "id"}]}
                                    ; in
                                    {:kind :if
                                     :children [{:kind "="
                                                 :children [{:kind :nil}
                                                            {:kind :sym
                                                             :name "row"}]}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "fail"}
                                                            {:kind ".."
                                                             :children [{:kind :str
                                                                         :value "entity not found: "}
                                                                        {:kind :sym
                                                                         :name "id"}]}]}]}
                                    {:kind :sym :name "row"}]}]}
            {:kind :fn
             :name "count-ok?"
             :params ["kind" "children" "names"]
             :children [{:kind :let
                         :names ["c" "n"]
                         :children [; c
                                    {:kind :length
                                     :children [{:kind :sym :name "children"}]}
                                    ; n
                                    {:kind :length
                                     :children [{:kind :sym :name "names"}]}
                                    ; in
                                    {:kind :if
                                     :children [{:kind "="
                                                 :children [{:kind :sym
                                                             :name "kind"}
                                                            {:kind :str
                                                             :value "if"}]}
                                                {:kind ">="
                                                 :children [{:kind :sym
                                                             :name "c"}
                                                            {:kind :int
                                                             :value 2}]}
                                                {:kind "="
                                                 :children [{:kind :sym
                                                             :name "kind"}
                                                            {:kind :str
                                                             :value "call"}]}
                                                {:kind ">="
                                                 :children [{:kind :sym
                                                             :name "c"}
                                                            {:kind :int
                                                             :value 1}]}
                                                {:kind "="
                                                 :children [{:kind :sym
                                                             :name "kind"}
                                                            {:kind :str
                                                             :value "length"}]}
                                                {:kind "="
                                                 :children [{:kind :sym
                                                             :name "c"}
                                                            {:kind :int
                                                             :value 1}]}
                                                {:kind "="
                                                 :children [{:kind :sym
                                                             :name "kind"}
                                                            {:kind :str
                                                             :value "let"}]}
                                                {:kind :and
                                                 :children [{:kind ">="
                                                             :children [{:kind :sym
                                                                         :name "n"}
                                                                        {:kind :int
                                                                         :value 1}]}
                                                            {:kind ">"
                                                             :children [{:kind :sym
                                                                         :name "c"}
                                                                        {:kind :sym
                                                                         :name "n"}]}]}
                                                {:kind "="
                                                 :children [{:kind :sym
                                                             :name "kind"}
                                                            {:kind :str
                                                             :value "do"}]}
                                                {:kind ">="
                                                 :children [{:kind :sym
                                                             :name "c"}
                                                            {:kind :int
                                                             :value 1}]}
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
                                                                         :value "var"}]}]}
                                                {:kind "="
                                                 :children [{:kind :sym
                                                             :name "c"}
                                                            {:kind :int
                                                             :value 1}]}
                                                {:kind "="
                                                 :children [{:kind :sym
                                                             :name "kind"}
                                                            {:kind :str
                                                             :value "set"}]}
                                                {:kind "="
                                                 :children [{:kind :sym
                                                             :name "c"}
                                                            {:kind :int
                                                             :value 2}]}
                                                {:kind "="
                                                 :children [{:kind :sym
                                                             :name "kind"}
                                                            {:kind :str
                                                             :value "each"}]}
                                                {:kind :and
                                                 :children [{:kind ">="
                                                             :children [{:kind :sym
                                                                         :name "n"}
                                                                        {:kind :int
                                                                         :value 1}]}
                                                            {:kind ">="
                                                             :children [{:kind :sym
                                                                         :name "c"}
                                                                        {:kind :int
                                                                         :value 2}]}]}
                                                {:kind "="
                                                 :children [{:kind :sym
                                                             :name "kind"}
                                                            {:kind :str
                                                             :value "for"}]}
                                                {:kind ">="
                                                 :children [{:kind :sym
                                                             :name "c"}
                                                            {:kind :int
                                                             :value 4}]}
                                                {:kind "="
                                                 :children [{:kind :sym
                                                             :name "kind"}
                                                            {:kind :str
                                                             :value "while"}]}
                                                {:kind ">="
                                                 :children [{:kind :sym
                                                             :name "c"}
                                                            {:kind :int
                                                             :value 2}]}
                                                {:kind "="
                                                 :children [{:kind :sym
                                                             :name "kind"}
                                                            {:kind :str
                                                             :value "table"}]}
                                                {:kind "="
                                                 :children [{:kind :sym
                                                             :name "n"}
                                                            {:kind :sym
                                                             :name "c"}]}
                                                {:kind "="
                                                 :children [{:kind :sym
                                                             :name "kind"}
                                                            {:kind :str
                                                             :value "."}]}
                                                {:kind ">="
                                                 :children [{:kind :sym
                                                             :name "c"}
                                                            {:kind :int
                                                             :value 2}]}
                                                ; else
                                                {:kind :bool :value true}]}]}]}
            {:kind :fn
             :name "head"
             :params ["s" "id"]
             :children [{:kind :let
                         :names ["row" "kind" "node" "children" "names"]
                         :children [; row
                                    {:kind :call
                                     :children [{:kind :sym :name "kind-of"}
                                                {:kind :sym :name "s"}
                                                {:kind :sym :name "id"}]}
                                    ; kind
                                    {:kind :sym :name "row.kind"}
                                    ; node
                                    {:kind :table
                                     :keys ["kind" "id"]
                                     :children [; "kind"
                                                {:kind :sym :name "kind"}
                                                ; "id"
                                                {:kind :sym :name "id"}]}
                                    ; children
                                    {:kind :call
                                     :children [{:kind :sym
                                                 :name "children-of"}
                                                {:kind :sym :name "s"}
                                                {:kind :sym :name "id"}]}
                                    ; names
                                    {:kind :call
                                     :children [{:kind :sym :name "names-of"}
                                                {:kind :sym :name "s"}
                                                {:kind :sym :name "id"}]}
                                    ; in
                                    {:kind :if
                                     :children [{:kind :not
                                                 :children [{:kind :call
                                                             :children [{:kind :sym
                                                                         :name "count-ok?"}
                                                                        {:kind :sym
                                                                         :name "kind"}
                                                                        {:kind :sym
                                                                         :name "children"}
                                                                        {:kind :sym
                                                                         :name "names"}]}]}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "fail"}
                                                            {:kind ".."
                                                             :children [{:kind :str
                                                                         :value "malformed node: entity "}
                                                                        {:kind :sym
                                                                         :name "id"}
                                                                        {:kind :str
                                                                         :value " has the wrong number of children or names for its kind"}]}]}]}
                                    {:kind :if
                                     :children [{:kind "="
                                                 :children [{:kind :sym
                                                             :name "kind"}
                                                            {:kind :str
                                                             :value "bool"}]}
                                                {:kind :set
                                                 :children [{:kind :sym
                                                             :name "node.value"}
                                                            {:kind "not="
                                                             :children [{:kind :int
                                                                         :value 0}
                                                                        {:kind :sym
                                                                         :name "row.value"}]}]}
                                                {:kind :or
                                                 :children [{:kind "="
                                                             :children [{:kind :sym
                                                                         :name "kind"}
                                                                        {:kind :str
                                                                         :value "int"}]}
                                                            {:kind "="
                                                             :children [{:kind :sym
                                                                         :name "kind"}
                                                                        {:kind :str
                                                                         :value "str"}]}]}
                                                {:kind :set
                                                 :children [{:kind :sym
                                                             :name "node.value"}
                                                            {:kind :sym
                                                             :name "row.value"}]}]}
                                    {:kind :if
                                     :children [{:kind "not="
                                                 :children [{:kind :nil}
                                                            {:kind :sym
                                                             :name "row.name"}]}
                                                {:kind :set
                                                 :children [{:kind :sym
                                                             :name "node.name"}
                                                            {:kind :sym
                                                             :name "row.name"}]}]}
                                    {:kind :if
                                     :children [{:kind "="
                                                 :children [{:kind :sym
                                                             :name "kind"}
                                                            {:kind :str
                                                             :value "fn"}]}
                                                {:kind :set
                                                 :children [{:kind :sym
                                                             :name "node.params"}
                                                            {:kind :sym
                                                             :name "names"}]}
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
                                                {:kind :set
                                                 :children [{:kind :sym
                                                             :name "node.names"}
                                                            {:kind :sym
                                                             :name "names"}]}
                                                {:kind "="
                                                 :children [{:kind :sym
                                                             :name "kind"}
                                                            {:kind :str
                                                             :value "table"}]}
                                                {:kind :set
                                                 :children [{:kind :sym
                                                             :name "node.keys"}
                                                            {:kind :sym
                                                             :name "names"}]}]}
                                    {:kind :table
                                     :keys ["children" "node"]
                                     :children [; "children"
                                                {:kind :sym :name "children"}
                                                ; "node"
                                                {:kind :sym :name "node"}]}]}]}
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
             :name "load"
             :params ["s" "id"]
             :children [{:kind :let
                         :names ["found" "node"]
                         :children [; found
                                    {:kind :call
                                     :children [{:kind :sym :name "head"}
                                                {:kind :sym :name "s"}
                                                {:kind :sym :name "id"}]}
                                    ; node
                                    {:kind :sym :name "found.node"}
                                    ; in
                                    {:kind :if
                                     :children [{:kind :not
                                                 :children [{:kind :call
                                                             :children [{:kind :sym
                                                                         :name "leaf?"}
                                                                        {:kind :sym
                                                                         :name "node.kind"}]}]}
                                                {:kind :let
                                                 :names ["children"]
                                                 :children [; children
                                                            {:kind :list
                                                             :children []}
                                                            ; in
                                                            {:kind :each
                                                             :names ["_"
                                                                     "child"]
                                                             :children [{:kind :call
                                                                         :children [{:kind :sym
                                                                                     :name "ipairs"}
                                                                                    {:kind :sym
                                                                                     :name "found.children"}]}
                                                                        {:kind :call
                                                                         :children [{:kind :sym
                                                                                     :name "table.insert"}
                                                                                    {:kind :sym
                                                                                     :name "children"}
                                                                                    {:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "load"}
                                                                                                {:kind :sym
                                                                                                 :name "s"}
                                                                                                {:kind :sym
                                                                                                 :name "child"}]}]}]}
                                                            {:kind :set
                                                             :children [{:kind :sym
                                                                         :name "node.children"}
                                                                        {:kind :sym
                                                                         :name "children"}]}]}]}
                                    {:kind :sym :name "node"}]}]}
            {:kind :fn
             :name "parents"
             :params ["s" "id"]
             :children [{:kind :call
                         :children [{:kind :sym :name "head"}
                                    {:kind :sym :name "s"}
                                    {:kind :sym :name "id"}]}
                        {:kind :let
                         :names ["out"]
                         :children [; out
                                    {:kind :list :children []}
                                    ; in
                                    {:kind :each
                                     :names ["_" "row"]
                                     :children [{:kind :call
                                                 :children [{:kind :sym
                                                             :name "ipairs"}
                                                            {:kind :call
                                                             :children [{:kind :sym
                                                                         :name "query"}
                                                                        {:kind :sym
                                                                         :name "s"}
                                                                        {:kind :str
                                                                         :value "SELECT parent_id, position FROM children WHERE child_id = ? ORDER BY parent_id, position"}
                                                                        {:kind :sym
                                                                         :name "id"}]}]}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "table.insert"}
                                                            {:kind :sym
                                                             :name "out"}
                                                            {:kind :list
                                                             :children [{:kind :sym
                                                                         :name "row.parent_id"}
                                                                        {:kind "+"
                                                                         :children [{:kind :sym
                                                                                     :name "row.position"}
                                                                                    {:kind :int
                                                                                     :value 1}]}]}]}]}
                                    {:kind :sym :name "out"}]}]}
            {:kind :local :name "max-paths" :children [{:kind :int :value 20}]}
            {:kind :fn
             :name "chains"
             :params ["s" "id"]
             :children [{:kind :call
                         :children [{:kind :sym :name "head"}
                                    {:kind :sym :name "s"}
                                    {:kind :sym :name "id"}]}
                        {:kind :var
                         :name "more"
                         :children [{:kind :bool :value false}]}
                        {:kind :var :name "walk" :children [{:kind :nil}]}
                        {:kind :let
                         :names ["done"]
                         :children [; done
                                    {:kind :list :children []}
                                    ; in
                                    {:kind :set
                                     :children [{:kind :sym :name "walk"}
                                                {:kind :fn
                                                 :params ["chain"]
                                                 :children [{:kind :if
                                                             :children [{:kind :not
                                                                         :children [{:kind :sym
                                                                                     :name "more"}]}
                                                                        {:kind :let
                                                                         :names ["top"
                                                                                 "ups"]
                                                                         :children [; top
                                                                                    {:kind "."
                                                                                     :children [{:kind "."
                                                                                                 :children [{:kind :sym
                                                                                                             :name "chain"}
                                                                                                            {:kind :length
                                                                                                             :children [{:kind :sym
                                                                                                                         :name "chain"}]}]}
                                                                                                {:kind :int
                                                                                                 :value 1}]}
                                                                                    ; ups
                                                                                    {:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "parents"}
                                                                                                {:kind :sym
                                                                                                 :name "s"}
                                                                                                {:kind :sym
                                                                                                 :name "top"}]}
                                                                                    ; in
                                                                                    {:kind :if
                                                                                     :children [{:kind "="
                                                                                                 :children [{:kind :int
                                                                                                             :value 0}
                                                                                                            {:kind :length
                                                                                                             :children [{:kind :sym
                                                                                                                         :name "ups"}]}]}
                                                                                                {:kind :if
                                                                                                 :children [{:kind "="
                                                                                                             :children [{:kind :sym
                                                                                                                         :name "max-paths"}
                                                                                                                        {:kind :length
                                                                                                                         :children [{:kind :sym
                                                                                                                                     :name "done"}]}]}
                                                                                                            {:kind :set
                                                                                                             :children [{:kind :sym
                                                                                                                         :name "more"}
                                                                                                                        {:kind :bool
                                                                                                                         :value true}]}
                                                                                                            ; else
                                                                                                            {:kind :call
                                                                                                             :children [{:kind :sym
                                                                                                                         :name "table.insert"}
                                                                                                                        {:kind :sym
                                                                                                                         :name "done"}
                                                                                                                        {:kind :sym
                                                                                                                         :name "chain"}]}]}
                                                                                                ; else
                                                                                                {:kind :each
                                                                                                 :names ["_"
                                                                                                         "up"]
                                                                                                 :children [{:kind :call
                                                                                                             :children [{:kind :sym
                                                                                                                         :name "ipairs"}
                                                                                                                        {:kind :sym
                                                                                                                         :name "ups"}]}
                                                                                                            {:kind :let
                                                                                                             :names ["next-chain"]
                                                                                                             :children [; next-chain
                                                                                                                        {:kind :list
                                                                                                                         :children []}
                                                                                                                        ; in
                                                                                                                        {:kind :each
                                                                                                                         :names ["_"
                                                                                                                                 "entry"]
                                                                                                                         :children [{:kind :call
                                                                                                                                     :children [{:kind :sym
                                                                                                                                                 :name "ipairs"}
                                                                                                                                                {:kind :sym
                                                                                                                                                 :name "chain"}]}
                                                                                                                                    {:kind :call
                                                                                                                                     :children [{:kind :sym
                                                                                                                                                 :name "table.insert"}
                                                                                                                                                {:kind :sym
                                                                                                                                                 :name "next-chain"}
                                                                                                                                                {:kind :list
                                                                                                                                                 :children [{:kind "."
                                                                                                                                                             :children [{:kind :sym
                                                                                                                                                                         :name "entry"}
                                                                                                                                                                        {:kind :int
                                                                                                                                                                         :value 1}]}
                                                                                                                                                            {:kind "."
                                                                                                                                                             :children [{:kind :sym
                                                                                                                                                                         :name "entry"}
                                                                                                                                                                        {:kind :int
                                                                                                                                                                         :value 2}]}]}]}]}
                                                                                                                        {:kind :let
                                                                                                                         :names ["last"]
                                                                                                                         :children [; last
                                                                                                                                    {:kind "."
                                                                                                                                     :children [{:kind :sym
                                                                                                                                                 :name "next-chain"}
                                                                                                                                                {:kind :length
                                                                                                                                                 :children [{:kind :sym
                                                                                                                                                             :name "next-chain"}]}]}
                                                                                                                                    ; in
                                                                                                                                    {:kind :set
                                                                                                                                     :children [{:kind "."
                                                                                                                                                 :children [{:kind :sym
                                                                                                                                                             :name "last"}
                                                                                                                                                            {:kind :int
                                                                                                                                                             :value 2}]}
                                                                                                                                                {:kind "."
                                                                                                                                                 :children [{:kind :sym
                                                                                                                                                             :name "up"}
                                                                                                                                                            {:kind :int
                                                                                                                                                             :value 2}]}]}]}
                                                                                                                        {:kind :call
                                                                                                                         :children [{:kind :sym
                                                                                                                                     :name "table.insert"}
                                                                                                                                    {:kind :sym
                                                                                                                                     :name "next-chain"}
                                                                                                                                    {:kind :list
                                                                                                                                     :children [{:kind "."
                                                                                                                                                 :children [{:kind :sym
                                                                                                                                                             :name "up"}
                                                                                                                                                            {:kind :int
                                                                                                                                                             :value 1}]}]}]}
                                                                                                                        {:kind :call
                                                                                                                         :children [{:kind :sym
                                                                                                                                     :name "walk"}
                                                                                                                                    {:kind :sym
                                                                                                                                     :name "next-chain"}]}]}]}]}]}]}]}]}
                                    {:kind :call
                                     :children [{:kind :sym :name "walk"}
                                                {:kind :list
                                                 :children [{:kind :list
                                                             :children [{:kind :sym
                                                                         :name "id"}]}]}]}
                                    {:kind :let
                                     :names ["out"]
                                     :children [; out
                                                {:kind :list :children []}
                                                ; in
                                                {:kind :each
                                                 :names ["_" "chain"]
                                                 :children [{:kind :call
                                                             :children [{:kind :sym
                                                                         :name "ipairs"}
                                                                        {:kind :sym
                                                                         :name "done"}]}
                                                            {:kind :let
                                                             :names ["heads"]
                                                             :children [; heads
                                                                        {:kind :list
                                                                         :children []}
                                                                        ; in
                                                                        {:kind :for
                                                                         :name "i"
                                                                         :children [{:kind :length
                                                                                     :children [{:kind :sym
                                                                                                 :name "chain"}]}
                                                                                    {:kind :int
                                                                                     :value 1}
                                                                                    {:kind :int
                                                                                     :value -1}
                                                                                    {:kind :let
                                                                                     :names ["found"
                                                                                             "node"
                                                                                             "below"]
                                                                                     :children [; found
                                                                                                {:kind :call
                                                                                                 :children [{:kind :sym
                                                                                                             :name "head"}
                                                                                                            {:kind :sym
                                                                                                             :name "s"}
                                                                                                            {:kind "."
                                                                                                             :children [{:kind "."
                                                                                                                         :children [{:kind :sym
                                                                                                                                     :name "chain"}
                                                                                                                                    {:kind :sym
                                                                                                                                     :name "i"}]}
                                                                                                                        {:kind :int
                                                                                                                         :value 1}]}]}
                                                                                                ; node
                                                                                                {:kind :sym
                                                                                                 :name "found.node"}
                                                                                                ; below
                                                                                                {:kind "."
                                                                                                 :children [{:kind :sym
                                                                                                             :name "chain"}
                                                                                                            {:kind :-
                                                                                                             :children [{:kind :sym
                                                                                                                         :name "i"}
                                                                                                                        {:kind :int
                                                                                                                         :value 1}]}]}
                                                                                                ; in
                                                                                                {:kind :set
                                                                                                 :children [{:kind :sym
                                                                                                             :name "node.children"}
                                                                                                            {:kind :sym
                                                                                                             :name "found.children"}]}
                                                                                                {:kind :if
                                                                                                 :children [{:kind :sym
                                                                                                             :name "below"}
                                                                                                            {:kind :set
                                                                                                             :children [{:kind :sym
                                                                                                                         :name "node.position"}
                                                                                                                        {:kind "."
                                                                                                                         :children [{:kind :sym
                                                                                                                                     :name "below"}
                                                                                                                                    {:kind :int
                                                                                                                                     :value 2}]}]}]}
                                                                                                {:kind :call
                                                                                                 :children [{:kind :sym
                                                                                                             :name "table.insert"}
                                                                                                            {:kind :sym
                                                                                                             :name "heads"}
                                                                                                            {:kind :sym
                                                                                                             :name "node"}]}]}]}
                                                                        {:kind :call
                                                                         :children [{:kind :sym
                                                                                     :name "table.insert"}
                                                                                    {:kind :sym
                                                                                     :name "out"}
                                                                                    {:kind :sym
                                                                                     :name "heads"}]}]}]}
                                                {:kind :table
                                                 :keys ["chains"
                                                        "more"
                                                        "limit"]
                                                 :children [; "chains"
                                                            {:kind :sym
                                                             :name "out"}
                                                            ; "more"
                                                            {:kind :sym
                                                             :name "more"}
                                                            ; "limit"
                                                            {:kind :sym
                                                             :name "max-paths"}]}]}]}]}
            {:kind :fn
             :name "refs"
             :params ["s" "ids"]
             :children [{:kind :let
                         :names ["out"]
                         :children [; out
                                    {:kind :list :children []}
                                    ; in
                                    {:kind :each
                                     :names ["_" "id"]
                                     :children [{:kind :call
                                                 :children [{:kind :sym
                                                             :name "ipairs"}
                                                            {:kind :sym
                                                             :name "ids"}]}
                                                {:kind :let
                                                 :names ["row"]
                                                 :children [; row
                                                            {:kind :call
                                                             :children [{:kind :sym
                                                                         :name "one"}
                                                                        {:kind :sym
                                                                         :name "s"}
                                                                        {:kind :str
                                                                         :value "SELECT kind FROM nodes WHERE id = ?"}
                                                                        {:kind :sym
                                                                         :name "id"}]}
                                                            ; in
                                                            {:kind :if
                                                             :children [{:kind "="
                                                                         :children [{:kind :nil}
                                                                                    {:kind :sym
                                                                                     :name "row"}]}
                                                                        {:kind :call
                                                                         :children [{:kind :sym
                                                                                     :name "fail"}
                                                                                    {:kind ".."
                                                                                     :children [{:kind :str
                                                                                                 :value "nonexistent child entity: "}
                                                                                                {:kind :sym
                                                                                                 :name "id"}]}]}]}
                                                            {:kind :call
                                                             :children [{:kind :sym
                                                                         :name "table.insert"}
                                                                        {:kind :sym
                                                                         :name "out"}
                                                                        {:kind :table
                                                                         :keys ["id"
                                                                                "kind"]
                                                                         :children [; "id"
                                                                                    {:kind :sym
                                                                                     :name "id"}
                                                                                    ; "kind"
                                                                                    {:kind :sym
                                                                                     :name "row.kind"}]}]}]}]}
                                    {:kind :sym :name "out"}]}]}
            {:kind :fn
             :name "write"
             :params ["s" "sql" "row"]
             :children [{:kind :let
                         :names ["stmt"]
                         :children [; stmt
                                    {:kind :call
                                     :children [{:kind :sym :name "s.prepare"}
                                                {:kind :sym :name "s"}
                                                {:kind :sym :name "sql"}]}
                                    ; in
                                    {:kind :if
                                     :children [{:kind "="
                                                 :children [{:kind :nil}
                                                            {:kind :sym
                                                             :name "stmt"}]}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "fail"}
                                                            {:kind ".."
                                                             :children [{:kind :str
                                                                         :value "couldn't write the store: "}
                                                                        {:kind :call
                                                                         :children [{:kind :sym
                                                                                     :name "s.errmsg"}
                                                                                    {:kind :sym
                                                                                     :name "s"}]}]}]}]}
                                    {:kind :for
                                     :name "i"
                                     :children [{:kind :int :value 1}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "stmt.bind_parameter_count"}
                                                            {:kind :sym
                                                             :name "stmt"}]}
                                                {:kind :int :value 1}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "stmt.bind"}
                                                            {:kind :sym
                                                             :name "stmt"}
                                                            {:kind :sym
                                                             :name "i"}
                                                            {:kind "."
                                                             :children [{:kind :sym
                                                                         :name "row"}
                                                                        {:kind :sym
                                                                         :name "i"}]}]}]}
                                    {:kind :let
                                     :names ["code" "message"]
                                     :children [; code
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "stmt.step"}
                                                            {:kind :sym
                                                             :name "stmt"}]}
                                                ; message
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "s.errmsg"}
                                                            {:kind :sym
                                                             :name "s"}]}
                                                ; in
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "stmt.finalize"}
                                                            {:kind :sym
                                                             :name "stmt"}]}
                                                {:kind :if
                                                 :children [{:kind "not="
                                                             :children [{:kind :sym
                                                                         :name "code"}
                                                                        {:kind :sym
                                                                         :name "sqlite.DONE"}]}
                                                            {:kind :call
                                                             :children [{:kind :sym
                                                                         :name "fail"}
                                                                        {:kind ".."
                                                                         :children [{:kind :str
                                                                                     :value "couldn't write the store: "}
                                                                                    {:kind :sym
                                                                                     :name "message"}]}]}]}]}]}]}
            {:kind :fn
             :name "names-for"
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
                                                             :value "fn"}]}
                                                {:kind :sym
                                                 :name "node.params"}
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
                                                {:kind :sym :name "node.names"}
                                                {:kind "="
                                                 :children [{:kind :sym
                                                             :name "kind"}
                                                            {:kind :str
                                                             :value "table"}]}
                                                {:kind :sym :name "node.keys"}
                                                ; else
                                                {:kind :list :children []}]}]}]}
            {:kind :fn
             :name "value-for"
             :params ["node"]
             :children [{:kind :if
                         :children [{:kind "="
                                     :children [{:kind :sym :name "node.kind"}
                                                {:kind :str :value "bool"}]}
                                    {:kind :if
                                     :children [{:kind :sym :name "node.value"}
                                                {:kind :int :value 1}
                                                ; else
                                                {:kind :int :value 0}]}
                                    {:kind :or
                                     :children [{:kind "="
                                                 :children [{:kind :sym
                                                             :name "node.kind"}
                                                            {:kind :str
                                                             :value "int"}]}
                                                {:kind "="
                                                 :children [{:kind :sym
                                                             :name "node.kind"}
                                                            {:kind :str
                                                             :value "str"}]}]}
                                    {:kind :sym :name "node.value"}]}]}
            {:kind :fn
             :name "write-children-and-names"
             :params ["s" "id" "node"]
             :children [{:kind :each
                         :names ["i" "child"]
                         :children [{:kind :call
                                     :children [{:kind :sym :name "ipairs"}
                                                {:kind :or
                                                 :children [{:kind :sym
                                                             :name "node.children"}
                                                            {:kind :list
                                                             :children []}]}]}
                                    {:kind :call
                                     :children [{:kind :sym :name "write"}
                                                {:kind :sym :name "s"}
                                                {:kind :str
                                                 :value "INSERT INTO children (parent_id, child_id, position) VALUES (?, ?, ?)"}
                                                {:kind :list
                                                 :children [{:kind :sym
                                                             :name "id"}
                                                            {:kind :sym
                                                             :name "child.id"}
                                                            {:kind :-
                                                             :children [{:kind :sym
                                                                         :name "i"}
                                                                        {:kind :int
                                                                         :value 1}]}]}]}]}
                        {:kind :each
                         :names ["i" "name"]
                         :children [{:kind :call
                                     :children [{:kind :sym :name "ipairs"}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "names-for"}
                                                            {:kind :sym
                                                             :name "node"}]}]}
                                    {:kind :call
                                     :children [{:kind :sym :name "write"}
                                                {:kind :sym :name "s"}
                                                {:kind :str
                                                 :value "INSERT INTO names (node_id, position, name) VALUES (?, ?, ?)"}
                                                {:kind :list
                                                 :children [{:kind :sym
                                                             :name "id"}
                                                            {:kind :-
                                                             :children [{:kind :sym
                                                                         :name "i"}
                                                                        {:kind :int
                                                                         :value 1}]}
                                                            {:kind :sym
                                                             :name "name"}]}]}]}]}
            {:kind :fn
             :name "insert-node"
             :params ["s" "node"]
             :children [{:kind :if
                         :children [{:kind :sym :name "node.id"}
                                    {:kind :sym :name "node.id"}
                                    ; else
                                    {:kind :let
                                     :names ["children"]
                                     :children [; children
                                                {:kind :list :children []}
                                                ; in
                                                {:kind :each
                                                 :names ["_" "child"]
                                                 :children [{:kind :call
                                                             :children [{:kind :sym
                                                                         :name "ipairs"}
                                                                        {:kind :or
                                                                         :children [{:kind :sym
                                                                                     :name "node.children"}
                                                                                    {:kind :list
                                                                                     :children []}]}]}
                                                            {:kind :call
                                                             :children [{:kind :sym
                                                                         :name "table.insert"}
                                                                        {:kind :sym
                                                                         :name "children"}
                                                                        {:kind :table
                                                                         :keys ["id"]
                                                                         :children [; "id"
                                                                                    {:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "insert-node"}
                                                                                                {:kind :sym
                                                                                                 :name "s"}
                                                                                                {:kind :sym
                                                                                                 :name "child"}]}]}]}]}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "write"}
                                                            {:kind :sym
                                                             :name "s"}
                                                            {:kind :str
                                                             :value "INSERT INTO nodes (kind, value, name) VALUES (?, ?, ?)"}
                                                            {:kind :list
                                                             :children [{:kind :sym
                                                                         :name "node.kind"}
                                                                        {:kind :call
                                                                         :children [{:kind :sym
                                                                                     :name "value-for"}
                                                                                    {:kind :sym
                                                                                     :name "node"}]}
                                                                        {:kind :sym
                                                                         :name "node.name"}]}]}
                                                {:kind :let
                                                 :names ["id"]
                                                 :children [; id
                                                            {:kind :call
                                                             :children [{:kind :sym
                                                                         :name "s.last_insert_rowid"}
                                                                        {:kind :sym
                                                                         :name "s"}]}
                                                            ; in
                                                            {:kind :call
                                                             :children [{:kind :sym
                                                                         :name "write-children-and-names"}
                                                                        {:kind :sym
                                                                         :name "s"}
                                                                        {:kind :sym
                                                                         :name "id"}
                                                                        {:kind :table
                                                                         :keys ["kind"
                                                                                "children"
                                                                                "params"
                                                                                "names"
                                                                                "keys"]
                                                                         :children [; "kind"
                                                                                    {:kind :sym
                                                                                     :name "node.kind"}
                                                                                    ; "children"
                                                                                    {:kind :sym
                                                                                     :name "children"}
                                                                                    ; "params"
                                                                                    {:kind :sym
                                                                                     :name "node.params"}
                                                                                    ; "names"
                                                                                    {:kind :sym
                                                                                     :name "node.names"}
                                                                                    ; "keys"
                                                                                    {:kind :sym
                                                                                     :name "node.keys"}]}]}
                                                            {:kind :sym
                                                             :name "id"}]}]}]}]}
            {:kind :fn
             :name "transaction"
             :params ["s" "f"]
             :children [{:kind :call
                         :children [{:kind :sym :name "write"}
                                    {:kind :sym :name "s"}
                                    {:kind :str :value "BEGIN"}
                                    {:kind :list :children []}]}
                        {:kind :let
                         :names ["outcome"]
                         :children [; outcome
                                    {:kind :list
                                     :children [{:kind :call
                                                 :children [{:kind :sym
                                                             :name "pcall"}
                                                            {:kind :sym
                                                             :name "f"}]}]}
                                    ; in
                                    {:kind :if
                                     :children [{:kind "."
                                                 :children [{:kind :sym
                                                             :name "outcome"}
                                                            {:kind :int
                                                             :value 1}]}
                                                {:kind :do
                                                 :children [{:kind :call
                                                             :children [{:kind :sym
                                                                         :name "write"}
                                                                        {:kind :sym
                                                                         :name "s"}
                                                                        {:kind :str
                                                                         :value "COMMIT"}
                                                                        {:kind :list
                                                                         :children []}]}
                                                            {:kind "."
                                                             :children [{:kind :sym
                                                                         :name "outcome"}
                                                                        {:kind :int
                                                                         :value 2}]}]}
                                                ; else
                                                {:kind :do
                                                 :children [{:kind :call
                                                             :children [{:kind :sym
                                                                         :name "s.exec"}
                                                                        {:kind :sym
                                                                         :name "s"}
                                                                        {:kind :str
                                                                         :value "ROLLBACK"}]}
                                                            {:kind :call
                                                             :children [{:kind :sym
                                                                         :name "error"}
                                                                        {:kind "."
                                                                         :children [{:kind :sym
                                                                                     :name "outcome"}
                                                                                    {:kind :int
                                                                                     :value 2}]}
                                                                        {:kind :int
                                                                         :value 0}]}]}]}]}]}
            {:kind :fn
             :name "insert"
             :params ["s" "tree"]
             :children [{:kind :call
                         :children [{:kind :sym :name "transaction"}
                                    {:kind :sym :name "s"}
                                    {:kind :fn
                                     :params []
                                     :children [{:kind :call
                                                 :children [{:kind :sym
                                                             :name "insert-node"}
                                                            {:kind :sym
                                                             :name "s"}
                                                            {:kind :sym
                                                             :name "tree"}]}]}]}]}
            {:kind :fn
             :name "node"
             :params ["s" "id"]
             :children [{:kind :let
                         :names ["found" "out"]
                         :children [; found
                                    {:kind :call
                                     :children [{:kind :sym :name "head"}
                                                {:kind :sym :name "s"}
                                                {:kind :sym :name "id"}]}
                                    ; out
                                    {:kind :sym :name "found.node"}
                                    ; in
                                    {:kind :if
                                     :children [{:kind :not
                                                 :children [{:kind :call
                                                             :children [{:kind :sym
                                                                         :name "leaf?"}
                                                                        {:kind :sym
                                                                         :name "out.kind"}]}]}
                                                {:kind :set
                                                 :children [{:kind :sym
                                                             :name "out.children"}
                                                            {:kind :call
                                                             :children [{:kind :sym
                                                                         :name "refs"}
                                                                        {:kind :sym
                                                                         :name "s"}
                                                                        {:kind :sym
                                                                         :name "found.children"}]}]}]}
                                    {:kind :sym :name "out"}]}]}
            {:kind :fn
             :name "within?"
             :params ["s" "root" "id"]
             :children [{:kind :let
                         :names ["stmt"]
                         :children [; stmt
                                    {:kind :call
                                     :children [{:kind :sym :name "s.prepare"}
                                                {:kind :sym :name "s"}
                                                {:kind :str
                                                 :value "WITH RECURSIVE subtree(id) AS (SELECT ? UNION SELECT child_id FROM children JOIN subtree ON parent_id = subtree.id) SELECT id FROM subtree WHERE id = ?"}]}
                                    ; in
                                    {:kind :call
                                     :children [{:kind :sym
                                                 :name "stmt.bind_values"}
                                                {:kind :sym :name "stmt"}
                                                {:kind :sym :name "root"}
                                                {:kind :sym :name "id"}]}
                                    {:kind :var
                                     :name "found"
                                     :children [{:kind :bool :value false}]}
                                    {:kind :each
                                     :names ["row"]
                                     :children [{:kind :call
                                                 :children [{:kind :sym
                                                             :name "stmt.nrows"}
                                                            {:kind :sym
                                                             :name "stmt"}]}
                                                {:kind :set
                                                 :children [{:kind :sym
                                                             :name "found"}
                                                            {:kind :bool
                                                             :value true}]}]}
                                    {:kind :call
                                     :children [{:kind :sym
                                                 :name "stmt.finalize"}
                                                {:kind :sym :name "stmt"}]}
                                    {:kind :sym :name "found"}]}]}
            {:kind :fn
             :name "update-row"
             :params ["s" "n"]
             :children [{:kind :call
                         :children [{:kind :sym :name "write"}
                                    {:kind :sym :name "s"}
                                    {:kind :str
                                     :value "UPDATE nodes SET kind = ?, value = ?, name = ? WHERE id = ?"}
                                    {:kind :list
                                     :children [{:kind :sym :name "n.kind"}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "value-for"}
                                                            {:kind :sym
                                                             :name "n"}]}
                                                {:kind :sym :name "n.name"}
                                                {:kind :sym :name "n.id"}]}]}
                        {:kind :call
                         :children [{:kind :sym :name "write"}
                                    {:kind :sym :name "s"}
                                    {:kind :str
                                     :value "DELETE FROM children WHERE parent_id = ?"}
                                    {:kind :list
                                     :children [{:kind :sym :name "n.id"}]}]}
                        {:kind :call
                         :children [{:kind :sym :name "write"}
                                    {:kind :sym :name "s"}
                                    {:kind :str
                                     :value "DELETE FROM names WHERE node_id = ?"}
                                    {:kind :list
                                     :children [{:kind :sym :name "n.id"}]}]}
                        {:kind :call
                         :children [{:kind :sym
                                     :name "write-children-and-names"}
                                    {:kind :sym :name "s"}
                                    {:kind :sym :name "n.id"}
                                    {:kind :sym :name "n"}]}]}
            {:kind :fn
             :name "update"
             :params ["s" "nodes"]
             :children [{:kind :call
                         :children [{:kind :sym :name "transaction"}
                                    {:kind :sym :name "s"}
                                    {:kind :fn
                                     :params []
                                     :children [{:kind :each
                                                 :names ["_" "n"]
                                                 :children [{:kind :call
                                                             :children [{:kind :sym
                                                                         :name "ipairs"}
                                                                        {:kind :sym
                                                                         :name "nodes"}]}
                                                            {:kind :call
                                                             :children [{:kind :sym
                                                                         :name "update-row"}
                                                                        {:kind :sym
                                                                         :name "s"}
                                                                        {:kind :sym
                                                                         :name "n"}]}]}]}]}]}
            {:kind :table
             :keys ["open"
                    "load"
                    "parents"
                    "chains"
                    "refs"
                    "insert"
                    "node"
                    "within?"
                    "update"]
             :children [; "open"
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
                        {:kind :sym :name "update"}]}]}
