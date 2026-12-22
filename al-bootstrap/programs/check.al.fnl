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
            {:kind :local
             :name "macro-forms"
             :children [{:kind :table
                         :keys ["macro"
                                "macros"
                                "import-macros"
                                "require-macros"
                                "eval-compiler"
                                "macrodebug"
                                "quote"
                                "unquote"]
                         :children [; "macro"
                                    {:kind :bool :value true}
                                    ; "macros"
                                    {:kind :bool :value true}
                                    ; "import-macros"
                                    {:kind :bool :value true}
                                    ; "require-macros"
                                    {:kind :bool :value true}
                                    ; "eval-compiler"
                                    {:kind :bool :value true}
                                    ; "macrodebug"
                                    {:kind :bool :value true}
                                    ; "quote"
                                    {:kind :bool :value true}
                                    ; "unquote"
                                    {:kind :bool :value true}]}]}
            {:kind :local
             :name "syntax-forms"
             :children [{:kind :table
                         :keys ["%"
                                "*"
                                "+"
                                "-"
                                "."
                                ".."
                                "/"
                                "//"
                                "<"
                                "<="
                                "="
                                ">"
                                ">="
                                "and"
                                "band"
                                "bnot"
                                "bor"
                                "bxor"
                                "comment"
                                "do"
                                "each"
                                "fn"
                                "for"
                                "global"
                                "hashfn"
                                "if"
                                "include"
                                "length"
                                "let"
                                "local"
                                "lshift"
                                "lua"
                                "not"
                                "not="
                                "or"
                                "pick-values"
                                "rshift"
                                "set"
                                "set-forcibly!"
                                "tail!"
                                "tset"
                                "values"
                                "var"
                                "while"
                                "accumulate"
                                "assert-repl"
                                "case"
                                "case-try"
                                "collect"
                                "doto"
                                "faccumulate"
                                "fcollect"
                                "icollect"
                                "lambda"
                                "match"
                                "match-try"
                                "partial"
                                "pick-args"
                                "when"
                                "with-open"]
                         :children [; "%"
                                    {:kind :bool :value true}
                                    ; "*"
                                    {:kind :bool :value true}
                                    ; "+"
                                    {:kind :bool :value true}
                                    ; "-"
                                    {:kind :bool :value true}
                                    ; "."
                                    {:kind :bool :value true}
                                    ; ".."
                                    {:kind :bool :value true}
                                    ; "/"
                                    {:kind :bool :value true}
                                    ; "//"
                                    {:kind :bool :value true}
                                    ; "<"
                                    {:kind :bool :value true}
                                    ; "<="
                                    {:kind :bool :value true}
                                    ; "="
                                    {:kind :bool :value true}
                                    ; ">"
                                    {:kind :bool :value true}
                                    ; ">="
                                    {:kind :bool :value true}
                                    ; "and"
                                    {:kind :bool :value true}
                                    ; "band"
                                    {:kind :bool :value true}
                                    ; "bnot"
                                    {:kind :bool :value true}
                                    ; "bor"
                                    {:kind :bool :value true}
                                    ; "bxor"
                                    {:kind :bool :value true}
                                    ; "comment"
                                    {:kind :bool :value true}
                                    ; "do"
                                    {:kind :bool :value true}
                                    ; "each"
                                    {:kind :bool :value true}
                                    ; "fn"
                                    {:kind :bool :value true}
                                    ; "for"
                                    {:kind :bool :value true}
                                    ; "global"
                                    {:kind :bool :value true}
                                    ; "hashfn"
                                    {:kind :bool :value true}
                                    ; "if"
                                    {:kind :bool :value true}
                                    ; "include"
                                    {:kind :bool :value true}
                                    ; "length"
                                    {:kind :bool :value true}
                                    ; "let"
                                    {:kind :bool :value true}
                                    ; "local"
                                    {:kind :bool :value true}
                                    ; "lshift"
                                    {:kind :bool :value true}
                                    ; "lua"
                                    {:kind :bool :value true}
                                    ; "not"
                                    {:kind :bool :value true}
                                    ; "not="
                                    {:kind :bool :value true}
                                    ; "or"
                                    {:kind :bool :value true}
                                    ; "pick-values"
                                    {:kind :bool :value true}
                                    ; "rshift"
                                    {:kind :bool :value true}
                                    ; "set"
                                    {:kind :bool :value true}
                                    ; "set-forcibly!"
                                    {:kind :bool :value true}
                                    ; "tail!"
                                    {:kind :bool :value true}
                                    ; "tset"
                                    {:kind :bool :value true}
                                    ; "values"
                                    {:kind :bool :value true}
                                    ; "var"
                                    {:kind :bool :value true}
                                    ; "while"
                                    {:kind :bool :value true}
                                    ; "accumulate"
                                    {:kind :bool :value true}
                                    ; "assert-repl"
                                    {:kind :bool :value true}
                                    ; "case"
                                    {:kind :bool :value true}
                                    ; "case-try"
                                    {:kind :bool :value true}
                                    ; "collect"
                                    {:kind :bool :value true}
                                    ; "doto"
                                    {:kind :bool :value true}
                                    ; "faccumulate"
                                    {:kind :bool :value true}
                                    ; "fcollect"
                                    {:kind :bool :value true}
                                    ; "icollect"
                                    {:kind :bool :value true}
                                    ; "lambda"
                                    {:kind :bool :value true}
                                    ; "match"
                                    {:kind :bool :value true}
                                    ; "match-try"
                                    {:kind :bool :value true}
                                    ; "partial"
                                    {:kind :bool :value true}
                                    ; "pick-args"
                                    {:kind :bool :value true}
                                    ; "when"
                                    {:kind :bool :value true}
                                    ; "with-open"
                                    {:kind :bool :value true}]}]}
            {:kind :local
             :name "literals"
             :children [{:kind :table
                         :keys ["nil" "true" "false"]
                         :children [; "nil"
                                    {:kind :bool :value true}
                                    ; "true"
                                    {:kind :bool :value true}
                                    ; "false"
                                    {:kind :bool :value true}]}]}
            {:kind :local
             :name "min-operands"
             :children [{:kind :table
                         :keys ["+"
                                "-"
                                "*"
                                "/"
                                "//"
                                "%"
                                ".."
                                "="
                                "not="
                                "<"
                                ">"
                                "<="
                                ">="
                                "and"
                                "or"
                                "not"
                                "band"
                                "bor"
                                "bxor"
                                "bnot"
                                "lshift"
                                "rshift"]
                         :children [; "+"
                                    {:kind :int :value 2}
                                    ; "-"
                                    {:kind :int :value 1}
                                    ; "*"
                                    {:kind :int :value 2}
                                    ; "/"
                                    {:kind :int :value 2}
                                    ; "//"
                                    {:kind :int :value 2}
                                    ; "%"
                                    {:kind :int :value 2}
                                    ; ".."
                                    {:kind :int :value 2}
                                    ; "="
                                    {:kind :int :value 2}
                                    ; "not="
                                    {:kind :int :value 2}
                                    ; "<"
                                    {:kind :int :value 2}
                                    ; ">"
                                    {:kind :int :value 2}
                                    ; "<="
                                    {:kind :int :value 2}
                                    ; ">="
                                    {:kind :int :value 2}
                                    ; "and"
                                    {:kind :int :value 2}
                                    ; "or"
                                    {:kind :int :value 2}
                                    ; "not"
                                    {:kind :int :value 1}
                                    ; "band"
                                    {:kind :int :value 2}
                                    ; "bor"
                                    {:kind :int :value 2}
                                    ; "bxor"
                                    {:kind :int :value 2}
                                    ; "bnot"
                                    {:kind :int :value 1}
                                    ; "lshift"
                                    {:kind :int :value 2}
                                    ; "rshift"
                                    {:kind :int :value 2}]}]}
            {:kind :local
             :name "max-operands"
             :children [{:kind :table
                         :keys ["%" "not" "bnot" "lshift" "rshift"]
                         :children [; "%"
                                    {:kind :int :value 2}
                                    ; "not"
                                    {:kind :int :value 1}
                                    ; "bnot"
                                    {:kind :int :value 1}
                                    ; "lshift"
                                    {:kind :int :value 2}
                                    ; "rshift"
                                    {:kind :int :value 2}]}]}
            {:kind :local
             :name "known"
             :children [{:kind :table
                         :keys ["int"
                                "bool"
                                "str"
                                "nil"
                                "sym"
                                "if"
                                "call"
                                "list"
                                "length"
                                "fn"
                                "let"
                                "do"
                                "local"
                                "var"
                                "set"
                                "each"
                                "for"
                                "while"
                                "table"
                                "."]
                         :children [; "int"
                                    {:kind :bool :value true}
                                    ; "bool"
                                    {:kind :bool :value true}
                                    ; "str"
                                    {:kind :bool :value true}
                                    ; "nil"
                                    {:kind :bool :value true}
                                    ; "sym"
                                    {:kind :bool :value true}
                                    ; "if"
                                    {:kind :bool :value true}
                                    ; "call"
                                    {:kind :bool :value true}
                                    ; "list"
                                    {:kind :bool :value true}
                                    ; "length"
                                    {:kind :bool :value true}
                                    ; "fn"
                                    {:kind :bool :value true}
                                    ; "let"
                                    {:kind :bool :value true}
                                    ; "do"
                                    {:kind :bool :value true}
                                    ; "local"
                                    {:kind :bool :value true}
                                    ; "var"
                                    {:kind :bool :value true}
                                    ; "set"
                                    {:kind :bool :value true}
                                    ; "each"
                                    {:kind :bool :value true}
                                    ; "for"
                                    {:kind :bool :value true}
                                    ; "while"
                                    {:kind :bool :value true}
                                    ; "table"
                                    {:kind :bool :value true}
                                    ; "."
                                    {:kind :bool :value true}]}]}
            {:kind :local
             :name "kinds"
             :children [{:kind :str
                         :value "int, bool, str, nil, sym, if, call, list, length, fn, let, do, local, var, set, each, for, while, table, \".\", or a Fennel operator such as \"+\""}]}
            {:kind :fn
             :name "sequence?"
             :params ["x"]
             :children [{:kind :var
                         :name "ok"
                         :children [{:kind "="
                                     :children [{:kind :call
                                                 :children [{:kind :sym
                                                             :name "type"}
                                                            {:kind :sym
                                                             :name "x"}]}
                                                {:kind :str :value "table"}]}]}
                        {:kind :var
                         :name "count"
                         :children [{:kind :int :value 0}]}
                        {:kind :if
                         :children [{:kind :sym :name "ok"}
                                    {:kind :each
                                     :names ["k" "_"]
                                     :children [{:kind :call
                                                 :children [{:kind :sym
                                                             :name "pairs"}
                                                            {:kind :sym
                                                             :name "x"}]}
                                                {:kind :if
                                                 :children [{:kind :and
                                                             :children [{:kind "="
                                                                         :children [{:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "math.type"}
                                                                                                {:kind :sym
                                                                                                 :name "k"}]}
                                                                                    {:kind :str
                                                                                     :value "integer"}]}
                                                                        {:kind ">="
                                                                         :children [{:kind :sym
                                                                                     :name "k"}
                                                                                    {:kind :int
                                                                                     :value 1}]}]}
                                                            {:kind :set
                                                             :children [{:kind :sym
                                                                         :name "count"}
                                                                        {:kind "+"
                                                                         :children [{:kind :sym
                                                                                     :name "count"}
                                                                                    {:kind :int
                                                                                     :value 1}]}]}
                                                            ; else
                                                            {:kind :set
                                                             :children [{:kind :sym
                                                                         :name "ok"}
                                                                        {:kind :bool
                                                                         :value false}]}]}]}]}
                        {:kind :if
                         :children [{:kind :sym :name "ok"}
                                    {:kind :for
                                     :name "i"
                                     :children [{:kind :int :value 1}
                                                {:kind :sym :name "count"}
                                                {:kind :int :value 1}
                                                {:kind :if
                                                 :children [{:kind "="
                                                             :children [{:kind :nil}
                                                                        {:kind "."
                                                                         :children [{:kind :sym
                                                                                     :name "x"}
                                                                                    {:kind :sym
                                                                                     :name "i"}]}]}
                                                            {:kind :set
                                                             :children [{:kind :sym
                                                                         :name "ok"}
                                                                        {:kind :bool
                                                                         :value false}]}]}]}]}
                        {:kind :sym :name "ok"}]}
            {:kind :fn
             :name "describe"
             :params ["x"]
             :children [{:kind :let
                         :names ["t"]
                         :children [; t
                                    {:kind :call
                                     :children [{:kind :sym :name "type"}
                                                {:kind :sym :name "x"}]}
                                    ; in
                                    {:kind :if
                                     :children [{:kind "="
                                                 :children [{:kind :sym
                                                             :name "t"}
                                                            {:kind :str
                                                             :value "string"}]}
                                                {:kind :str :value "a string"}
                                                {:kind "="
                                                 :children [{:kind :sym
                                                             :name "t"}
                                                            {:kind :str
                                                             :value "boolean"}]}
                                                {:kind :str :value "a boolean"}
                                                {:kind "="
                                                 :children [{:kind :sym
                                                             :name "t"}
                                                            {:kind :str
                                                             :value "number"}]}
                                                {:kind :if
                                                 :children [{:kind "="
                                                             :children [{:kind :call
                                                                         :children [{:kind :sym
                                                                                     :name "math.type"}
                                                                                    {:kind :sym
                                                                                     :name "x"}]}
                                                                        {:kind :str
                                                                         :value "integer"}]}
                                                            {:kind :str
                                                             :value "an integer"}
                                                            ; else
                                                            {:kind :str
                                                             :value "a number"}]}
                                                {:kind "="
                                                 :children [{:kind :sym
                                                             :name "t"}
                                                            {:kind :str
                                                             :value "table"}]}
                                                {:kind :if
                                                 :children [{:kind "="
                                                             :children [{:kind :nil}
                                                                        {:kind :call
                                                                         :children [{:kind :sym
                                                                                     :name "next"}
                                                                                    {:kind :sym
                                                                                     :name "x"}]}]}
                                                            {:kind :str
                                                             :value "an empty table"}
                                                            {:kind :call
                                                             :children [{:kind :sym
                                                                         :name "sequence?"}
                                                                        {:kind :sym
                                                                         :name "x"}]}
                                                            {:kind :str
                                                             :value "a sequence"}
                                                            ; else
                                                            {:kind :str
                                                             :value "a table"}]}
                                                ; else
                                                {:kind :sym :name "t"}]}]}]}
            {:kind :fn
             :name "well-formed?"
             :params ["field"]
             :children [{:kind "not="
                         :children [{:kind :nil}
                                    {:kind :call
                                     :children [{:kind :sym
                                                 :name "string.find"}
                                                {:kind :sym :name "field"}
                                                {:kind :str
                                                 :value "^[A-Za-z_][A-Za-z0-9_!?*+<>=/%%%-]*$"}]}]}]}
            {:kind :fn
             :name "classify"
             :params ["s"]
             :children [{:kind :if
                         :children [{:kind "."
                                     :children [{:kind :sym
                                                 :name "macro-forms"}
                                                {:kind :sym :name "s"}]}
                                    {:kind ".."
                                     :children [{:kind :str :value "`"}
                                                {:kind :sym :name "s"}
                                                {:kind :str
                                                 :value "` is a Fennel macro form, and Al has no macros: a program is the tree in the store, and a macro would run a different program from the one stored"}]}
                                    {:kind "."
                                     :children [{:kind :sym
                                                 :name "syntax-forms"}
                                                {:kind :sym :name "s"}]}
                                    {:kind ".."
                                     :children [{:kind :str :value "`"}
                                                {:kind :sym :name "s"}
                                                {:kind :str
                                                 :value "` is a Fennel special form or built-in macro, so it can't be a name; where Al supports the form, it is a node kind of its own"}]}
                                    {:kind "."
                                     :children [{:kind :sym :name "literals"}
                                                {:kind :sym :name "s"}]}
                                    {:kind ".."
                                     :children [{:kind :str :value "`"}
                                                {:kind :sym :name "s"}
                                                {:kind :str
                                                 :value "` is a Fennel literal, so it can't be a name"}]}]}]}
            {:kind :fn
             :name "reference-error"
             :params ["s"]
             :children [{:kind :var
                         :name "formed"
                         :children [{:kind :bool :value true}]}
                        {:kind :each
                         :names ["field"]
                         :children [{:kind :call
                                     :children [{:kind :sym
                                                 :name "string.gmatch"}
                                                {:kind ".."
                                                 :children [{:kind :sym
                                                             :name "s"}
                                                            {:kind :str
                                                             :value "."}]}
                                                {:kind :str :value "([^.]*)%."}]}
                                    {:kind :if
                                     :children [{:kind :not
                                                 :children [{:kind :call
                                                             :children [{:kind :sym
                                                                         :name "well-formed?"}
                                                                        {:kind :sym
                                                                         :name "field"}]}]}
                                                {:kind :set
                                                 :children [{:kind :sym
                                                             :name "formed"}
                                                            {:kind :bool
                                                             :value false}]}]}]}
                        {:kind :if
                         :children [{:kind :sym :name "formed"}
                                    {:kind :call
                                     :children [{:kind :sym :name "classify"}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "string.match"}
                                                            {:kind :sym
                                                             :name "s"}
                                                            {:kind :str
                                                             :value "^[^.]*"}]}]}
                                    ; else
                                    {:kind :or
                                     :children [{:kind :call
                                                 :children [{:kind :sym
                                                             :name "classify"}
                                                            {:kind :sym
                                                             :name "s"}]}
                                                {:kind ".."
                                                 :children [{:kind :str
                                                             :value "invalid symbol "}
                                                            {:kind :call
                                                             :children [{:kind :sym
                                                                         :name "string->fennel"}
                                                                        {:kind :sym
                                                                         :name "s"}]}
                                                            {:kind :str
                                                             :value ": each field starts with a letter or _ and has letters, digits, and _-!?*+<>=/%, with . between the fields of a multi-symbol (for example `n`, `empty?`, or `table.insert`)"}]}]}]}]}
            {:kind :fn
             :name "binding-error"
             :params ["s"]
             :children [{:kind :or
                         :children [{:kind :call
                                     :children [{:kind :sym
                                                 :name "reference-error"}
                                                {:kind :sym :name "s"}]}
                                    {:kind :if
                                     :children [{:kind :call
                                                 :children [{:kind :sym
                                                             :name "string.find"}
                                                            {:kind :sym
                                                             :name "s"}
                                                            {:kind :str
                                                             :value "."}
                                                            {:kind :int
                                                             :value 1}
                                                            {:kind :bool
                                                             :value true}]}
                                                {:kind ".."
                                                 :children [{:kind :call
                                                             :children [{:kind :sym
                                                                         :name "string->fennel"}
                                                                        {:kind :sym
                                                                         :name "s"}]}
                                                            {:kind :str
                                                             :value " is a multi-symbol, which can name a field but can't be bound; bind a plain symbol such as `x`"}]}]}]}]}
            {:kind :fn :name "no-error" :params ["s"] :children [{:kind :nil}]}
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
             :name "allowed"
             :params ["kind"]
             :children [{:kind :if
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
                                                             :value "bool"}]}
                                                {:kind "="
                                                 :children [{:kind :sym
                                                             :name "kind"}
                                                            {:kind :str
                                                             :value "str"}]}]}
                                    {:kind :table
                                     :keys ["kind" "value"]
                                     :children [; "kind"
                                                {:kind :bool :value true}
                                                ; "value"
                                                {:kind :bool :value true}]}
                                    {:kind "="
                                     :children [{:kind :sym :name "kind"}
                                                {:kind :str :value "nil"}]}
                                    {:kind :table
                                     :keys ["kind"]
                                     :children [; "kind"
                                                {:kind :bool :value true}]}
                                    {:kind "="
                                     :children [{:kind :sym :name "kind"}
                                                {:kind :str :value "sym"}]}
                                    {:kind :table
                                     :keys ["kind" "name"]
                                     :children [; "kind"
                                                {:kind :bool :value true}
                                                ; "name"
                                                {:kind :bool :value true}]}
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
                                    {:kind :table
                                     :keys ["kind" "names" "children"]
                                     :children [; "kind"
                                                {:kind :bool :value true}
                                                ; "names"
                                                {:kind :bool :value true}
                                                ; "children"
                                                {:kind :bool :value true}]}
                                    {:kind "="
                                     :children [{:kind :sym :name "kind"}
                                                {:kind :str :value "fn"}]}
                                    {:kind :table
                                     :keys ["kind" "name" "params" "children"]
                                     :children [; "kind"
                                                {:kind :bool :value true}
                                                ; "name"
                                                {:kind :bool :value true}
                                                ; "params"
                                                {:kind :bool :value true}
                                                ; "children"
                                                {:kind :bool :value true}]}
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
                                                             :value "var"}]}
                                                {:kind "="
                                                 :children [{:kind :sym
                                                             :name "kind"}
                                                            {:kind :str
                                                             :value "for"}]}]}
                                    {:kind :table
                                     :keys ["kind" "name" "children"]
                                     :children [; "kind"
                                                {:kind :bool :value true}
                                                ; "name"
                                                {:kind :bool :value true}
                                                ; "children"
                                                {:kind :bool :value true}]}
                                    {:kind "="
                                     :children [{:kind :sym :name "kind"}
                                                {:kind :str :value "table"}]}
                                    {:kind :table
                                     :keys ["kind" "keys" "children"]
                                     :children [; "kind"
                                                {:kind :bool :value true}
                                                ; "keys"
                                                {:kind :bool :value true}
                                                ; "children"
                                                {:kind :bool :value true}]}
                                    ; else
                                    {:kind :table
                                     :keys ["kind" "children"]
                                     :children [; "kind"
                                                {:kind :bool :value true}
                                                ; "children"
                                                {:kind :bool :value true}]}]}]}
            {:kind :fn
             :name "missing"
             :params ["node" "key"]
             :children [{:kind ".."
                         :children [{:kind :str :value "this :"}
                                    {:kind :sym :name "node.kind"}
                                    {:kind :str :value " node needs a :"}
                                    {:kind :sym :name "key"}
                                    {:kind :str :value " field"}]}]}
            {:kind :fn
             :name "string-field"
             :params ["node" "key"]
             :children [{:kind :let
                         :names ["value"]
                         :children [; value
                                    {:kind "."
                                     :children [{:kind :sym :name "node"}
                                                {:kind :sym :name "key"}]}
                                    ; in
                                    {:kind :if
                                     :children [{:kind "="
                                                 :children [{:kind :nil}
                                                            {:kind :sym
                                                             :name "value"}]}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "missing"}
                                                            {:kind :sym
                                                             :name "node"}
                                                            {:kind :sym
                                                             :name "key"}]}
                                                {:kind "not="
                                                 :children [{:kind :call
                                                             :children [{:kind :sym
                                                                         :name "type"}
                                                                        {:kind :sym
                                                                         :name "value"}]}
                                                            {:kind :str
                                                             :value "string"}]}
                                                {:kind ".."
                                                 :children [{:kind :str
                                                             :value ":"}
                                                            {:kind :sym
                                                             :name "key"}
                                                            {:kind :str
                                                             :value " must be a string, not "}
                                                            {:kind :call
                                                             :children [{:kind :sym
                                                                         :name "describe"}
                                                                        {:kind :sym
                                                                         :name "value"}]}]}]}]}]}
            {:kind :fn
             :name "value-field"
             :params ["node" "expected" "ok?"]
             :children [{:kind :if
                         :children [{:kind "="
                                     :children [{:kind :nil}
                                                {:kind :sym :name "node.value"}]}
                                    {:kind :call
                                     :children [{:kind :sym :name "missing"}
                                                {:kind :sym :name "node"}
                                                {:kind :str :value "value"}]}
                                    {:kind :not
                                     :children [{:kind :call
                                                 :children [{:kind :sym
                                                             :name "ok?"}
                                                            {:kind :sym
                                                             :name "node.value"}]}]}
                                    {:kind ".."
                                     :children [{:kind :str
                                                 :value "the :value of a :"}
                                                {:kind :sym :name "node.kind"}
                                                {:kind :str
                                                 :value " node must be "}
                                                {:kind :sym :name "expected"}
                                                {:kind :str :value ", not "}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "describe"}
                                                            {:kind :sym
                                                             :name "node.value"}]}]}]}]}
            {:kind :fn
             :name "sequence-items"
             :params ["items" "key" "parse"]
             :children [{:kind :var :name "err" :children [{:kind :nil}]}
                        {:kind :let
                         :names ["seen"]
                         :children [; seen
                                    {:kind :table :keys [] :children []}
                                    ; in
                                    {:kind :each
                                     :names ["_" "item"]
                                     :children [{:kind :call
                                                 :children [{:kind :sym
                                                             :name "ipairs"}
                                                            {:kind :sym
                                                             :name "items"}]}
                                                {:kind :if
                                                 :children [{:kind "="
                                                             :children [{:kind :nil}
                                                                        {:kind :sym
                                                                         :name "err"}]}
                                                            {:kind :set
                                                             :children [{:kind :sym
                                                                         :name "err"}
                                                                        {:kind :if
                                                                         :children [{:kind "not="
                                                                                     :children [{:kind :call
                                                                                                 :children [{:kind :sym
                                                                                                             :name "type"}
                                                                                                            {:kind :sym
                                                                                                             :name "item"}]}
                                                                                                {:kind :str
                                                                                                 :value "string"}]}
                                                                                    {:kind ".."
                                                                                     :children [{:kind :str
                                                                                                 :value "a name must be a string, not "}
                                                                                                {:kind :call
                                                                                                 :children [{:kind :sym
                                                                                                             :name "describe"}
                                                                                                            {:kind :sym
                                                                                                             :name "item"}]}]}
                                                                                    {:kind :and
                                                                                     :children [{:kind "="
                                                                                                 :children [{:kind :sym
                                                                                                             :name "key"}
                                                                                                            {:kind :str
                                                                                                             :value "keys"}]}
                                                                                                {:kind "="
                                                                                                 :children [{:kind :sym
                                                                                                             :name "item"}
                                                                                                            {:kind :str
                                                                                                             :value ""}]}]}
                                                                                    {:kind :str
                                                                                     :value "an empty key: each key in :keys must have at least one character"}
                                                                                    ; else
                                                                                    {:kind :or
                                                                                     :children [{:kind :call
                                                                                                 :children [{:kind :sym
                                                                                                             :name "parse"}
                                                                                                            {:kind :sym
                                                                                                             :name "item"}]}
                                                                                                {:kind :if
                                                                                                 :children [{:kind "."
                                                                                                             :children [{:kind :sym
                                                                                                                         :name "seen"}
                                                                                                                        {:kind :sym
                                                                                                                         :name "item"}]}
                                                                                                            {:kind :if
                                                                                                             :children [{:kind "="
                                                                                                                         :children [{:kind :sym
                                                                                                                                     :name "key"}
                                                                                                                                    {:kind :str
                                                                                                                                     :value "keys"}]}
                                                                                                                        {:kind ".."
                                                                                                                         :children [{:kind :str
                                                                                                                                     :value "duplicate key "}
                                                                                                                                    {:kind :call
                                                                                                                                     :children [{:kind :sym
                                                                                                                                                 :name "string->fennel"}
                                                                                                                                                {:kind :sym
                                                                                                                                                 :name "item"}]}
                                                                                                                                    {:kind :str
                                                                                                                                     :value ": the keys in :keys must differ"}]}
                                                                                                                        ; else
                                                                                                                        {:kind ".."
                                                                                                                         :children [{:kind :str
                                                                                                                                     :value "duplicate name "}
                                                                                                                                    {:kind :sym
                                                                                                                                     :name "item"}
                                                                                                                                    {:kind :str
                                                                                                                                     :value ": the names in :"}
                                                                                                                                    {:kind :sym
                                                                                                                                     :name "key"}
                                                                                                                                    {:kind :str
                                                                                                                                     :value " must differ"}]}]}
                                                                                                            ; else
                                                                                                            {:kind :do
                                                                                                             :children [{:kind :set
                                                                                                                         :children [{:kind "."
                                                                                                                                     :children [{:kind :sym
                                                                                                                                                 :name "seen"}
                                                                                                                                                {:kind :sym
                                                                                                                                                 :name "item"}]}
                                                                                                                                    {:kind :bool
                                                                                                                                     :value true}]}
                                                                                                                        {:kind :nil}]}]}]}]}]}]}]}
                                    {:kind :sym :name "err"}]}]}
            {:kind :fn
             :name "sequence-field"
             :params ["node" "key" "what" "parse"]
             :children [{:kind :let
                         :names ["value"]
                         :children [; value
                                    {:kind "."
                                     :children [{:kind :sym :name "node"}
                                                {:kind :sym :name "key"}]}
                                    ; in
                                    {:kind :if
                                     :children [{:kind "="
                                                 :children [{:kind :nil}
                                                            {:kind :sym
                                                             :name "value"}]}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "missing"}
                                                            {:kind :sym
                                                             :name "node"}
                                                            {:kind :sym
                                                             :name "key"}]}
                                                {:kind :not
                                                 :children [{:kind :call
                                                             :children [{:kind :sym
                                                                         :name "sequence?"}
                                                                        {:kind :sym
                                                                         :name "value"}]}]}
                                                {:kind ".."
                                                 :children [{:kind :str
                                                             :value ":"}
                                                            {:kind :sym
                                                             :name "key"}
                                                            {:kind :str
                                                             :value " must be a sequence of "}
                                                            {:kind :sym
                                                             :name "what"}
                                                            {:kind :str
                                                             :value " such as [\"n\"], not "}
                                                            {:kind :call
                                                             :children [{:kind :sym
                                                                         :name "describe"}
                                                                        {:kind :sym
                                                                         :name "value"}]}]}
                                                ; else
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "sequence-items"}
                                                            {:kind :sym
                                                             :name "value"}
                                                            {:kind :sym
                                                             :name "key"}
                                                            {:kind :sym
                                                             :name "parse"}]}]}]}]}
            {:kind :fn
             :name "fields-error"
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
                                                             :value "int"}]}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "value-field"}
                                                            {:kind :sym
                                                             :name "node"}
                                                            {:kind :str
                                                             :value "an integer"}
                                                            {:kind :fn
                                                             :params ["v"]
                                                             :children [{:kind "="
                                                                         :children [{:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "math.type"}
                                                                                                {:kind :sym
                                                                                                 :name "v"}]}
                                                                                    {:kind :str
                                                                                     :value "integer"}]}]}]}
                                                {:kind "="
                                                 :children [{:kind :sym
                                                             :name "kind"}
                                                            {:kind :str
                                                             :value "bool"}]}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "value-field"}
                                                            {:kind :sym
                                                             :name "node"}
                                                            {:kind :str
                                                             :value "true or false"}
                                                            {:kind :fn
                                                             :params ["v"]
                                                             :children [{:kind "="
                                                                         :children [{:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "type"}
                                                                                                {:kind :sym
                                                                                                 :name "v"}]}
                                                                                    {:kind :str
                                                                                     :value "boolean"}]}]}]}
                                                {:kind "="
                                                 :children [{:kind :sym
                                                             :name "kind"}
                                                            {:kind :str
                                                             :value "str"}]}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "value-field"}
                                                            {:kind :sym
                                                             :name "node"}
                                                            {:kind :str
                                                             :value "a string"}
                                                            {:kind :fn
                                                             :params ["v"]
                                                             :children [{:kind "="
                                                                         :children [{:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "type"}
                                                                                                {:kind :sym
                                                                                                 :name "v"}]}
                                                                                    {:kind :str
                                                                                     :value "string"}]}]}]}
                                                {:kind "="
                                                 :children [{:kind :sym
                                                             :name "kind"}
                                                            {:kind :str
                                                             :value "sym"}]}
                                                {:kind :or
                                                 :children [{:kind :call
                                                             :children [{:kind :sym
                                                                         :name "string-field"}
                                                                        {:kind :sym
                                                                         :name "node"}
                                                                        {:kind :str
                                                                         :value "name"}]}
                                                            {:kind :call
                                                             :children [{:kind :sym
                                                                         :name "reference-error"}
                                                                        {:kind :sym
                                                                         :name "node.name"}]}]}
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
                                                {:kind :or
                                                 :children [{:kind :call
                                                             :children [{:kind :sym
                                                                         :name "sequence-field"}
                                                                        {:kind :sym
                                                                         :name "node"}
                                                                        {:kind :str
                                                                         :value "names"}
                                                                        {:kind :str
                                                                         :value "names"}
                                                                        {:kind :sym
                                                                         :name "binding-error"}]}
                                                            {:kind :if
                                                             :children [{:kind "="
                                                                         :children [{:kind :int
                                                                                     :value 0}
                                                                                    {:kind :length
                                                                                     :children [{:kind :sym
                                                                                                 :name "node.names"}]}]}
                                                                        {:kind ".."
                                                                         :children [{:kind :if
                                                                                     :children [{:kind "="
                                                                                                 :children [{:kind :sym
                                                                                                             :name "kind"}
                                                                                                            {:kind :str
                                                                                                             :value "let"}]}
                                                                                                {:kind :str
                                                                                                 :value "a :let"}
                                                                                                ; else
                                                                                                {:kind :str
                                                                                                 :value "an :each"}]}
                                                                                    {:kind :str
                                                                                     :value " node needs at least one name in :names"}]}]}]}
                                                {:kind "="
                                                 :children [{:kind :sym
                                                             :name "kind"}
                                                            {:kind :str
                                                             :value "fn"}]}
                                                {:kind :or
                                                 :children [{:kind :if
                                                             :children [{:kind "not="
                                                                         :children [{:kind :nil}
                                                                                    {:kind :sym
                                                                                     :name "node.name"}]}
                                                                        {:kind :if
                                                                         :children [{:kind "not="
                                                                                     :children [{:kind :call
                                                                                                 :children [{:kind :sym
                                                                                                             :name "type"}
                                                                                                            {:kind :sym
                                                                                                             :name "node.name"}]}
                                                                                                {:kind :str
                                                                                                 :value "string"}]}
                                                                                    {:kind ".."
                                                                                     :children [{:kind :str
                                                                                                 :value ":name must be a string, not "}
                                                                                                {:kind :call
                                                                                                 :children [{:kind :sym
                                                                                                             :name "describe"}
                                                                                                            {:kind :sym
                                                                                                             :name "node.name"}]}]}
                                                                                    ; else
                                                                                    {:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "binding-error"}
                                                                                                {:kind :sym
                                                                                                 :name "node.name"}]}]}]}
                                                            {:kind :call
                                                             :children [{:kind :sym
                                                                         :name "sequence-field"}
                                                                        {:kind :sym
                                                                         :name "node"}
                                                                        {:kind :str
                                                                         :value "params"}
                                                                        {:kind :str
                                                                         :value "names"}
                                                                        {:kind :sym
                                                                         :name "binding-error"}]}]}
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
                                                                         :value "var"}]}
                                                            {:kind "="
                                                             :children [{:kind :sym
                                                                         :name "kind"}
                                                                        {:kind :str
                                                                         :value "for"}]}]}
                                                {:kind :or
                                                 :children [{:kind :call
                                                             :children [{:kind :sym
                                                                         :name "string-field"}
                                                                        {:kind :sym
                                                                         :name "node"}
                                                                        {:kind :str
                                                                         :value "name"}]}
                                                            {:kind :call
                                                             :children [{:kind :sym
                                                                         :name "binding-error"}
                                                                        {:kind :sym
                                                                         :name "node.name"}]}]}
                                                {:kind "="
                                                 :children [{:kind :sym
                                                             :name "kind"}
                                                            {:kind :str
                                                             :value "table"}]}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "sequence-field"}
                                                            {:kind :sym
                                                             :name "node"}
                                                            {:kind :str
                                                             :value "keys"}
                                                            {:kind :str
                                                             :value "strings"}
                                                            {:kind :sym
                                                             :name "no-error"}]}
                                                {:kind :or
                                                 :children [{:kind "."
                                                             :children [{:kind :sym
                                                                         :name "known"}
                                                                        {:kind :sym
                                                                         :name "kind"}]}
                                                            {:kind "."
                                                             :children [{:kind :sym
                                                                         :name "min-operands"}
                                                                        {:kind :sym
                                                                         :name "kind"}]}]}
                                                {:kind :nil}
                                                ; else
                                                {:kind ".."
                                                 :children [{:kind :str
                                                             :value "unknown node kind :"}
                                                            {:kind :sym
                                                             :name "kind"}
                                                            {:kind :str
                                                             :value ": expected "}
                                                            {:kind :sym
                                                             :name "kinds"}]}]}]}]}
            {:kind :fn
             :name "children-error"
             :params ["node"]
             :children [{:kind :if
                         :children [{:kind "="
                                     :children [{:kind :nil}
                                                {:kind :sym
                                                 :name "node.children"}]}
                                    {:kind :call
                                     :children [{:kind :sym :name "missing"}
                                                {:kind :sym :name "node"}
                                                {:kind :str :value "children"}]}
                                    {:kind :not
                                     :children [{:kind :call
                                                 :children [{:kind :sym
                                                             :name "sequence?"}
                                                            {:kind :sym
                                                             :name "node.children"}]}]}
                                    {:kind ".."
                                     :children [{:kind :str
                                                 :value ":children must be a sequence, not "}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "describe"}
                                                            {:kind :sym
                                                             :name "node.children"}]}]}]}]}
            {:kind :fn
             :name "unknown-field"
             :params ["node"]
             :children [{:kind :let
                         :names ["fields" "extra"]
                         :children [; fields
                                    {:kind :call
                                     :children [{:kind :sym :name "allowed"}
                                                {:kind :sym :name "node.kind"}]}
                                    ; extra
                                    {:kind :list :children []}
                                    ; in
                                    {:kind :each
                                     :names ["key" "_"]
                                     :children [{:kind :call
                                                 :children [{:kind :sym
                                                             :name "pairs"}
                                                            {:kind :sym
                                                             :name "node"}]}
                                                {:kind :if
                                                 :children [{:kind :not
                                                             :children [{:kind "."
                                                                         :children [{:kind :sym
                                                                                     :name "fields"}
                                                                                    {:kind :sym
                                                                                     :name "key"}]}]}
                                                            {:kind :call
                                                             :children [{:kind :sym
                                                                         :name "table.insert"}
                                                                        {:kind :sym
                                                                         :name "extra"}
                                                                        {:kind :sym
                                                                         :name "key"}]}]}]}
                                    {:kind :call
                                     :children [{:kind :sym :name "table.sort"}
                                                {:kind :sym :name "extra"}]}
                                    {:kind :if
                                     :children [{:kind "<"
                                                 :children [{:kind :int
                                                             :value 0}
                                                            {:kind :length
                                                             :children [{:kind :sym
                                                                         :name "extra"}]}]}
                                                {:kind ".."
                                                 :children [{:kind :str
                                                             :value "a :"}
                                                            {:kind :sym
                                                             :name "node.kind"}
                                                            {:kind :str
                                                             :value " node has no :"}
                                                            {:kind "."
                                                             :children [{:kind :sym
                                                                         :name "extra"}
                                                                        {:kind :int
                                                                         :value 1}]}
                                                            {:kind :str
                                                             :value " field"}]}]}]}]}
            {:kind :fn
             :name "at-least"
             :params ["n" "least" "what"]
             :children [{:kind :if
                         :children [{:kind "<"
                                     :children [{:kind :sym :name "n"}
                                                {:kind :sym :name "least"}]}
                                    {:kind ".."
                                     :children [{:kind :str :value "at least "}
                                                {:kind :sym :name "least"}
                                                {:kind :str :value " "}
                                                {:kind :sym :name "what"}]}]}]}
            {:kind :fn
             :name "exactly"
             :params ["n" "want" "what"]
             :children [{:kind :if
                         :children [{:kind "not="
                                     :children [{:kind :sym :name "n"}
                                                {:kind :sym :name "want"}]}
                                    {:kind ".."
                                     :children [{:kind :sym :name "want"}
                                                {:kind :str :value " "}
                                                {:kind :sym :name "what"}]}]}]}
            {:kind :fn
             :name "operands"
             :params ["n" "kind"]
             :children [{:kind :let
                         :names ["least" "most" "what"]
                         :children [; least
                                    {:kind "."
                                     :children [{:kind :sym
                                                 :name "min-operands"}
                                                {:kind :sym :name "kind"}]}
                                    ; most
                                    {:kind "."
                                     :children [{:kind :sym
                                                 :name "max-operands"}
                                                {:kind :sym :name "kind"}]}
                                    ; what
                                    {:kind :if
                                     :children [{:kind "="
                                                 :children [{:kind :sym
                                                             :name "least"}
                                                            {:kind :int
                                                             :value 1}]}
                                                {:kind :str
                                                 :value "child (the operand)"}
                                                ; else
                                                {:kind :str
                                                 :value "children (the operands)"}]}
                                    ; in
                                    {:kind :if
                                     :children [{:kind "="
                                                 :children [{:kind :sym
                                                             :name "most"}
                                                            {:kind :sym
                                                             :name "least"}]}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "exactly"}
                                                            {:kind :sym
                                                             :name "n"}
                                                            {:kind :sym
                                                             :name "least"}
                                                            {:kind :sym
                                                             :name "what"}]}
                                                ; else
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "at-least"}
                                                            {:kind :sym
                                                             :name "n"}
                                                            {:kind :sym
                                                             :name "least"}
                                                            {:kind :sym
                                                             :name "what"}]}]}]}]}
            {:kind :fn
             :name "count-error"
             :params ["node"]
             :children [{:kind :let
                         :names ["kind" "n" "expected"]
                         :children [; kind
                                    {:kind :sym :name "node.kind"}
                                    ; n
                                    {:kind :length
                                     :children [{:kind :sym
                                                 :name "node.children"}]}
                                    ; expected
                                    {:kind :if
                                     :children [{:kind "="
                                                 :children [{:kind :sym
                                                             :name "kind"}
                                                            {:kind :str
                                                             :value "if"}]}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "at-least"}
                                                            {:kind :sym
                                                             :name "n"}
                                                            {:kind :int
                                                             :value 2}
                                                            {:kind :str
                                                             :value "children (a condition and a branch, more pairs, then an optional else)"}]}
                                                {:kind "="
                                                 :children [{:kind :sym
                                                             :name "kind"}
                                                            {:kind :str
                                                             :value "call"}]}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "at-least"}
                                                            {:kind :sym
                                                             :name "n"}
                                                            {:kind :int
                                                             :value 1}
                                                            {:kind :str
                                                             :value "child (the callee)"}]}
                                                {:kind "="
                                                 :children [{:kind :sym
                                                             :name "kind"}
                                                            {:kind :str
                                                             :value "length"}]}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "exactly"}
                                                            {:kind :sym
                                                             :name "n"}
                                                            {:kind :int
                                                             :value 1}
                                                            {:kind :str
                                                             :value "child (the list)"}]}
                                                {:kind :or
                                                 :children [{:kind "="
                                                             :children [{:kind :sym
                                                                         :name "kind"}
                                                                        {:kind :str
                                                                         :value "fn"}]}
                                                            {:kind "="
                                                             :children [{:kind :sym
                                                                         :name "kind"}
                                                                        {:kind :str
                                                                         :value "do"}]}]}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "at-least"}
                                                            {:kind :sym
                                                             :name "n"}
                                                            {:kind :int
                                                             :value 1}
                                                            {:kind :str
                                                             :value "child (the body)"}]}
                                                {:kind "="
                                                 :children [{:kind :sym
                                                             :name "kind"}
                                                            {:kind :str
                                                             :value "let"}]}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "at-least"}
                                                            {:kind :sym
                                                             :name "n"}
                                                            {:kind "+"
                                                             :children [{:kind :length
                                                                         :children [{:kind :sym
                                                                                     :name "node.names"}]}
                                                                        {:kind :int
                                                                         :value 1}]}
                                                            {:kind :str
                                                             :value "children (one value per name, then at least one body expression)"}]}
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
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "exactly"}
                                                            {:kind :sym
                                                             :name "n"}
                                                            {:kind :int
                                                             :value 1}
                                                            {:kind :str
                                                             :value "child (the value)"}]}
                                                {:kind "="
                                                 :children [{:kind :sym
                                                             :name "kind"}
                                                            {:kind :str
                                                             :value "set"}]}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "exactly"}
                                                            {:kind :sym
                                                             :name "n"}
                                                            {:kind :int
                                                             :value 2}
                                                            {:kind :str
                                                             :value "children (target, value)"}]}
                                                {:kind "="
                                                 :children [{:kind :sym
                                                             :name "kind"}
                                                            {:kind :str
                                                             :value "each"}]}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "at-least"}
                                                            {:kind :sym
                                                             :name "n"}
                                                            {:kind :int
                                                             :value 2}
                                                            {:kind :str
                                                             :value "children (the iterator, then the body)"}]}
                                                {:kind "="
                                                 :children [{:kind :sym
                                                             :name "kind"}
                                                            {:kind :str
                                                             :value "while"}]}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "at-least"}
                                                            {:kind :sym
                                                             :name "n"}
                                                            {:kind :int
                                                             :value 2}
                                                            {:kind :str
                                                             :value "children (the condition, then the body)"}]}
                                                {:kind "="
                                                 :children [{:kind :sym
                                                             :name "kind"}
                                                            {:kind :str
                                                             :value "for"}]}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "at-least"}
                                                            {:kind :sym
                                                             :name "n"}
                                                            {:kind :int
                                                             :value 4}
                                                            {:kind :str
                                                             :value "children (start, stop, step, then the body)"}]}
                                                {:kind "="
                                                 :children [{:kind :sym
                                                             :name "kind"}
                                                            {:kind :str
                                                             :value "table"}]}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "exactly"}
                                                            {:kind :sym
                                                             :name "n"}
                                                            {:kind :length
                                                             :children [{:kind :sym
                                                                         :name "node.keys"}]}
                                                            {:kind :str
                                                             :value "children (one value per key)"}]}
                                                {:kind "="
                                                 :children [{:kind :sym
                                                             :name "kind"}
                                                            {:kind :str
                                                             :value "."}]}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "at-least"}
                                                            {:kind :sym
                                                             :name "n"}
                                                            {:kind :int
                                                             :value 2}
                                                            {:kind :str
                                                             :value "children (the table, then the keys)"}]}
                                                {:kind "."
                                                 :children [{:kind :sym
                                                             :name "min-operands"}
                                                            {:kind :sym
                                                             :name "kind"}]}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "operands"}
                                                            {:kind :sym
                                                             :name "n"}
                                                            {:kind :sym
                                                             :name "kind"}]}]}
                                    ; in
                                    {:kind :if
                                     :children [{:kind :sym :name "expected"}
                                                {:kind ".."
                                                 :children [{:kind :str
                                                             :value "a :"}
                                                            {:kind :sym
                                                             :name "kind"}
                                                            {:kind :str
                                                             :value " node has "}
                                                            {:kind :sym
                                                             :name "expected"}
                                                            {:kind :str
                                                             :value ", but this one has "}
                                                            {:kind :sym
                                                             :name "n"}
                                                            {:kind :str
                                                             :value " children"}]}]}]}]}
            {:kind :fn
             :name "target-error"
             :params ["node"]
             :children [{:kind :let
                         :names ["target"]
                         :children [; target
                                    {:kind :if
                                     :children [{:kind "="
                                                 :children [{:kind :sym
                                                             :name "node.kind"}
                                                            {:kind :str
                                                             :value "set"}]}
                                                {:kind "."
                                                 :children [{:kind :sym
                                                             :name "node.children"}
                                                            {:kind :int
                                                             :value 1}]}]}
                                    ; in
                                    {:kind :if
                                     :children [{:kind :and
                                                 :children [{:kind "="
                                                             :children [{:kind :call
                                                                         :children [{:kind :sym
                                                                                     :name "type"}
                                                                                    {:kind :sym
                                                                                     :name "target"}]}
                                                                        {:kind :str
                                                                         :value "table"}]}
                                                            {:kind "="
                                                             :children [{:kind :call
                                                                         :children [{:kind :sym
                                                                                     :name "type"}
                                                                                    {:kind :sym
                                                                                     :name "target.kind"}]}
                                                                        {:kind :str
                                                                         :value "string"}]}
                                                            {:kind "not="
                                                             :children [{:kind :sym
                                                                         :name "target.kind"}
                                                                        {:kind :str
                                                                         :value "sym"}]}
                                                            {:kind "not="
                                                             :children [{:kind :sym
                                                                         :name "target.kind"}
                                                                        {:kind :str
                                                                         :value "."}]}]}
                                                {:kind ".."
                                                 :children [{:kind :str
                                                             :value "a :set node assigns to a :sym or a :. node, but its target is a :"}
                                                            {:kind :sym
                                                             :name "target.kind"}
                                                            {:kind :str
                                                             :value " node"}]}]}]}]}
            {:kind :fn
             :name "own-error"
             :params ["node"]
             :children [{:kind :if
                         :children [{:kind :or
                                     :children [{:kind "not="
                                                 :children [{:kind :call
                                                             :children [{:kind :sym
                                                                         :name "type"}
                                                                        {:kind :sym
                                                                         :name "node"}]}
                                                            {:kind :str
                                                             :value "table"}]}
                                                {:kind :and
                                                 :children [{:kind "not="
                                                             :children [{:kind :nil}
                                                                        {:kind :call
                                                                         :children [{:kind :sym
                                                                                     :name "next"}
                                                                                    {:kind :sym
                                                                                     :name "node"}]}]}
                                                            {:kind :call
                                                             :children [{:kind :sym
                                                                         :name "sequence?"}
                                                                        {:kind :sym
                                                                         :name "node"}]}]}]}
                                    {:kind ".."
                                     :children [{:kind :str
                                                 :value "expected a node table such as {:kind :int :value 1}, not "}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "describe"}
                                                            {:kind :sym
                                                             :name "node"}]}]}
                                    {:kind "="
                                     :children [{:kind :nil}
                                                {:kind :sym :name "node.kind"}]}
                                    {:kind :str
                                     :value "this table has no :kind, so it isn't a node"}
                                    {:kind "not="
                                     :children [{:kind :call
                                                 :children [{:kind :sym
                                                             :name "type"}
                                                            {:kind :sym
                                                             :name "node.kind"}]}
                                                {:kind :str :value "string"}]}
                                    {:kind ".."
                                     :children [{:kind :str
                                                 :value ":kind must be a string such as :int, not "}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "describe"}
                                                            {:kind :sym
                                                             :name "node.kind"}]}]}
                                    {:kind :call
                                     :children [{:kind :sym :name "leaf?"}
                                                {:kind :sym :name "node.kind"}]}
                                    {:kind :or
                                     :children [{:kind :call
                                                 :children [{:kind :sym
                                                             :name "fields-error"}
                                                            {:kind :sym
                                                             :name "node"}]}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "unknown-field"}
                                                            {:kind :sym
                                                             :name "node"}]}]}
                                    ; else
                                    {:kind :or
                                     :children [{:kind :call
                                                 :children [{:kind :sym
                                                             :name "fields-error"}
                                                            {:kind :sym
                                                             :name "node"}]}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "children-error"}
                                                            {:kind :sym
                                                             :name "node"}]}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "unknown-field"}
                                                            {:kind :sym
                                                             :name "node"}]}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "count-error"}
                                                            {:kind :sym
                                                             :name "node"}]}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "target-error"}
                                                            {:kind :sym
                                                             :name "node"}]}]}]}]}
            {:kind :fn
             :name "names-text"
             :params ["names"]
             :children [{:kind ".."
                         :children [{:kind :str :value "["}
                                    {:kind :call
                                     :children [{:kind :sym
                                                 :name "table.concat"}
                                                {:kind :sym :name "names"}
                                                {:kind :str :value " "}]}
                                    {:kind :str :value "]"}]}]}
            {:kind :fn
             :name "detail"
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
                                                {:kind :if
                                                 :children [{:kind :sym
                                                             :name "node.name"}
                                                            {:kind ".."
                                                             :children [{:kind :str
                                                                         :value " "}
                                                                        {:kind :sym
                                                                         :name "node.name"}
                                                                        {:kind :str
                                                                         :value " "}
                                                                        {:kind :call
                                                                         :children [{:kind :sym
                                                                                     :name "names-text"}
                                                                                    {:kind :sym
                                                                                     :name "node.params"}]}]}
                                                            ; else
                                                            {:kind ".."
                                                             :children [{:kind :str
                                                                         :value " "}
                                                                        {:kind :call
                                                                         :children [{:kind :sym
                                                                                     :name "names-text"}
                                                                                    {:kind :sym
                                                                                     :name "node.params"}]}]}]}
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
                                                 :children [{:kind :str
                                                             :value " "}
                                                            {:kind :call
                                                             :children [{:kind :sym
                                                                         :name "names-text"}
                                                                        {:kind :sym
                                                                         :name "node.names"}]}]}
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
                                                                         :value "var"}]}
                                                            {:kind "="
                                                             :children [{:kind :sym
                                                                         :name "kind"}
                                                                        {:kind :str
                                                                         :value "for"}]}]}
                                                {:kind ".."
                                                 :children [{:kind :str
                                                             :value " "}
                                                            {:kind :sym
                                                             :name "node.name"}]}
                                                ; else
                                                {:kind :str :value ""}]}]}]}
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
             :name "fail"
             :params ["message" "node" "label" "path"]
             :children [{:kind :let
                         :names ["lines" "kind"]
                         :children [; lines
                                    {:kind :list :children []}
                                    ; kind
                                    {:kind :if
                                     :children [{:kind :and
                                                 :children [{:kind "="
                                                             :children [{:kind :call
                                                                         :children [{:kind :sym
                                                                                     :name "type"}
                                                                                    {:kind :sym
                                                                                     :name "node"}]}
                                                                        {:kind :str
                                                                         :value "table"}]}
                                                            {:kind "="
                                                             :children [{:kind :call
                                                                         :children [{:kind :sym
                                                                                     :name "type"}
                                                                                    {:kind :sym
                                                                                     :name "node.kind"}]}
                                                                        {:kind :str
                                                                         :value "string"}]}]}
                                                {:kind :sym :name "node.kind"}
                                                ; else
                                                {:kind :str :value "?"}]}
                                    ; in
                                    {:kind :each
                                     :names ["_" "line"]
                                     :children [{:kind :call
                                                 :children [{:kind :sym
                                                             :name "ipairs"}
                                                            {:kind :sym
                                                             :name "path"}]}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "table.insert"}
                                                            {:kind :sym
                                                             :name "lines"}
                                                            {:kind :sym
                                                             :name "line"}]}]}
                                    {:kind :call
                                     :children [{:kind :sym
                                                 :name "table.insert"}
                                                {:kind :sym :name "lines"}
                                                {:kind ".."
                                                 :children [{:kind :call
                                                             :children [{:kind :sym
                                                                         :name "string.rep"}
                                                                        {:kind :str
                                                                         :value "  "}
                                                                        {:kind :length
                                                                         :children [{:kind :sym
                                                                                     :name "path"}]}]}
                                                            {:kind :sym
                                                             :name "label"}
                                                            {:kind :sym
                                                             :name "kind"}]}]}
                                    {:kind ".."
                                     :children [{:kind :sym :name "message"}
                                                {:kind :str :value "\n"}
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "table.concat"}
                                                            {:kind :sym
                                                             :name "lines"}
                                                            {:kind :str
                                                             :value "\n"}]}]}]}]}
            {:kind :var :name "check-node" :children [{:kind :nil}]}
            {:kind :set
             :children [{:kind :sym :name "check-node"}
                        {:kind :fn
                         :params ["node" "label" "path"]
                         :children [{:kind :let
                                     :names ["err"]
                                     :children [; err
                                                {:kind :call
                                                 :children [{:kind :sym
                                                             :name "own-error"}
                                                            {:kind :sym
                                                             :name "node"}]}
                                                ; in
                                                {:kind :if
                                                 :children [{:kind :sym
                                                             :name "err"}
                                                            {:kind :call
                                                             :children [{:kind :sym
                                                                         :name "fail"}
                                                                        {:kind :sym
                                                                         :name "err"}
                                                                        {:kind :sym
                                                                         :name "node"}
                                                                        {:kind :sym
                                                                         :name "label"}
                                                                        {:kind :sym
                                                                         :name "path"}]}
                                                            {:kind :call
                                                             :children [{:kind :sym
                                                                         :name "leaf?"}
                                                                        {:kind :sym
                                                                         :name "node.kind"}]}
                                                            {:kind :nil}
                                                            ; else
                                                            {:kind :do
                                                             :children [{:kind :call
                                                                         :children [{:kind :sym
                                                                                     :name "table.insert"}
                                                                                    {:kind :sym
                                                                                     :name "path"}
                                                                                    {:kind ".."
                                                                                     :children [{:kind :call
                                                                                                 :children [{:kind :sym
                                                                                                             :name "string.rep"}
                                                                                                            {:kind :str
                                                                                                             :value "  "}
                                                                                                            {:kind :length
                                                                                                             :children [{:kind :sym
                                                                                                                         :name "path"}]}]}
                                                                                                {:kind :sym
                                                                                                 :name "label"}
                                                                                                {:kind :sym
                                                                                                 :name "node.kind"}
                                                                                                {:kind :call
                                                                                                 :children [{:kind :sym
                                                                                                             :name "detail"}
                                                                                                            {:kind :sym
                                                                                                             :name "node"}]}]}]}
                                                                        {:kind :var
                                                                         :name "found"
                                                                         :children [{:kind :nil}]}
                                                                        {:kind :each
                                                                         :names ["i"
                                                                                 "child"]
                                                                         :children [{:kind :call
                                                                                     :children [{:kind :sym
                                                                                                 :name "ipairs"}
                                                                                                {:kind :sym
                                                                                                 :name "node.children"}]}
                                                                                    {:kind :if
                                                                                     :children [{:kind "="
                                                                                                 :children [{:kind :nil}
                                                                                                            {:kind :sym
                                                                                                             :name "found"}]}
                                                                                                {:kind :set
                                                                                                 :children [{:kind :sym
                                                                                                             :name "found"}
                                                                                                            {:kind :call
                                                                                                             :children [{:kind :sym
                                                                                                                         :name "check-node"}
                                                                                                                        {:kind :sym
                                                                                                                         :name "child"}
                                                                                                                        {:kind :call
                                                                                                                         :children [{:kind :sym
                                                                                                                                     :name "label-in"}
                                                                                                                                    {:kind :sym
                                                                                                                                     :name "node"}
                                                                                                                                    {:kind :sym
                                                                                                                                     :name "i"}]}
                                                                                                                        {:kind :sym
                                                                                                                         :name "path"}]}]}]}]}
                                                                        {:kind :call
                                                                         :children [{:kind :sym
                                                                                     :name "table.remove"}
                                                                                    {:kind :sym
                                                                                     :name "path"}]}
                                                                        {:kind :sym
                                                                         :name "found"}]}]}]}]}]}
            {:kind :fn
             :params ["tree" "node-only"]
             :children [{:kind :if
                         :children [{:kind :sym :name "node-only"}
                                    {:kind :or
                                     :children [{:kind :call
                                                 :children [{:kind :sym
                                                             :name "own-error"}
                                                            {:kind :sym
                                                             :name "tree"}]}
                                                {:kind :str :value ""}]}
                                    ; else
                                    {:kind :or
                                     :children [{:kind :call
                                                 :children [{:kind :sym
                                                             :name "check-node"}
                                                            {:kind :sym
                                                             :name "tree"}
                                                            {:kind :str
                                                             :value ""}
                                                            {:kind :list
                                                             :children []}]}
                                                {:kind :str :value ""}]}]}]}]}
