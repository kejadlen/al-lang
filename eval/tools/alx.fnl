;; alx: the al arm's tools. Reads and edits the Al programs in a store,
;; taking new code as Fennel fragments on stdin. bin/alx runs it; the design
;; is docs/plans/2026-12-21-alx-design.md.
;;
;; It holds no rules of its own about what a valid tree is: the store, the
;; checker, the show program, the outline program, and the edit program are
;; the pinned al's, found on fennel's path.
(local fennel (require :fennel))
(local store (require :store))
(local check (require :check))
(local show (require :show))
(local outline (require :outline))
(local edit (require :edit))
(local read (require :read))

(local usage "usage:
  alx programs
  alx find PROGRAM [--name NAME] [--kind KIND] [--text TEXT]
  alx show ID
  alx outline ID [--depth N]
  alx replace ID                              (fragment on stdin)
  alx insert PARENT POSITION [--name NAME]    (fragment on stdin)
  alx remove PARENT POSITION

A fragment is one Fennel form. In it, $123 stands for the existing node 123.")

(local find-limit 50)

(fn fail [message] (error {: message :code 1} 0))
(fn usage-error [message] (error {:message (.. message "\n\n" usage) :code 2} 0))

(fn environment [name]
  (or (os.getenv name) (fail (.. name " isn't set; it names " (if (= name "ALX_DB") "the store's database file" name)))))

;; The programs' roots, as [[name id] ...], from the file beside the store.
(fn roots []
  (let [path (.. (environment "ALX_DB") ".roots")
        f (or (io.open path "r") (fail (.. "couldn't read the programs' roots from " path)))
        out (icollect [line (f:lines)]
              (let [(name id) (line:match "^(%S+) (%d+)$")]
                (when name [name (tonumber id)])))]
    (f:close)
    out))

(fn root-named [name]
  (or (accumulate [found nil _ [n id] (ipairs (roots))] (or found (when (= n name) id)))
      (fail (.. "no program named " name "; `alx programs` lists them"))))

(fn root? [id]
  (accumulate [found false _ [_ root] (ipairs (roots))] (or found (= root id))))

(fn integer [word what]
  (or (and word (word:match "^%d+$") (tonumber word))
      (usage-error (.. "expected " what ", an integer such as 7, not " (tostring word)))))

;; ARGS split into positional words and the values of the FLAGS it may have.
(fn parse [args flags]
  (let [words [] options {}]
    (var i 1)
    (while (<= i (length args))
      (let [word (. args i)]
        (if (. flags word)
            (do
              (when (= nil (. args (+ i 1))) (usage-error (.. word " needs a value")))
              (tset options (word:sub 3) (. args (+ i 1)))
              (set i (+ i 2)))
            (word:match "^%-%-")
            (usage-error (.. "unknown option " word))
            (do (table.insert words word) (set i (+ i 1))))))
    (values words options)))

(fn expect-words [words n command]
  (when (not= n (length words))
    (usage-error (.. "alx " command " takes " n " argument" (if (= n 1) "" "s") ", not " (length words)))))

(fn formatted [text]
  (let [path (os.tmpname)
        f (assert (io.open path "wb"))]
    (f:write text)
    (f:close)
    (let [p (io.popen (.. "fnlfmt '" path "' 2>/dev/null"))
          out (p:read "a")
          ok (p:close)]
      (os.remove path)
      (if (and ok (not= out "")) (pick-values 1 (out:gsub "\n+$" "")) text))))

;; A node's line as `al tree` prints it, without its ID.
(fn line-of [node]
  (let [text (outline {:tree {:kind node.kind :id 0 :value node.value :name node.name
                              :params node.params :names node.names :keys node.keys}})]
    (text:match "^0 (.*)$")))

;; ---- reads ----

(fn programs []
  (each [_ [name id] (ipairs (roots))] (print (.. name " " id))))

(fn names-of [node]
  (let [out [node.name]]
    (each [_ key (ipairs [:params :names :keys])]
      (each [_ name (ipairs (or (. node key) []))] (table.insert out name)))
    out))

(fn matches? [node options]
  (and (or (not options.kind) (= node.kind options.kind))
       (or (not options.name)
           (accumulate [found false _ name (ipairs (names-of node))] (or found (= name options.name))))
       (or (not options.text)
           (accumulate [found (and (= (type node.value) "string")
                                   (not= nil (node.value:find options.text 1 true)))
                        _ name (ipairs (names-of node))]
             (or found (not= nil (name:find options.text 1 true)))))))

(fn find [s args]
  (let [(words options) (parse args {:--name true :--kind true :--text true})]
    (expect-words words 1 "find")
    (when (not (or options.name options.kind options.text))
      (usage-error "alx find needs at least one of --name, --kind, and --text"))
    (let [found []]
      (var walk nil)
      (set walk (fn [node within]
                  (when (matches? node options)
                    (table.insert found (.. node.id "\t" (line-of node)
                                            (if (= 0 (length within)) ""
                                                (.. "\tin " (table.concat within " > "))))))
                  (let [inner (if (and node.name (or (= node.kind "fn") (= node.kind "local") (= node.kind "var")))
                                  (doto (icollect [_ w (ipairs within)] w)
                                    (table.insert (.. node.kind " " node.name)))
                                  within)]
                    (each [_ child (ipairs (or node.children []))] (walk child inner)))))
      (walk (store.load s (root-named (. words 1))) [])
      (for [i 1 (math.min find-limit (length found))] (print (. found i)))
      (when (< find-limit (length found))
        (print (.. "... and " (- (length found) find-limit) " more; narrow the search")))
      (when (= 0 (length found)) (fail "nothing matches")))))

(fn show-node [s args]
  (let [(words) (parse args {})]
    (expect-words words 1 "show")
    (print (formatted (show (store.load s (integer (. words 1) "an entity ID")))))))

(fn outline-node [s args]
  (let [(words options) (parse args {:--depth true})]
    (expect-words words 1 "outline")
    (print (outline {:tree (store.load s (integer (. words 1) "an entity ID"))
                     :max-depth (when options.depth (integer options.depth "a depth"))}))))

;; ---- writes ----

;; A copy of NODE without the IDs a loaded tree carries, which the checker
;; refuses as unknown fields.
(fn without-ids [node]
  (let [out {}]
    (each [k v (pairs node)]
      (when (not= k :id)
        (tset out k (if (= k :children) (icollect [_ c (ipairs v)] (without-ids c)) v))))
    out))

;; TREE with each {:ref ID} resolved by RESOLVE.
(fn resolved [tree resolve]
  (if tree.ref (resolve tree.ref)
      (let [out {}]
        (each [k v (pairs tree)]
          (tset out k (if (= k :children) (icollect [_ c (ipairs v)] (resolved c resolve)) v)))
        out)))

;; Reads the fragment on stdin, checks it with the nodes it refers to in
;; place, and inserts it. Returns the new node's ID. A fragment that is
;; only a reference, `$123`, inserts nothing and returns that ID.
(fn insert-fragment [s]
  (let [tree (read (io.read "a"))
        err (check (resolved tree #(without-ids (store.load s $))))]
    (when (not= err "") (fail (.. "the fragment isn't a valid Al tree: " err)))
    (if tree.ref
        (do (store.node s tree.ref) tree.ref)
        (store.insert s (resolved tree #(. (store.refs s [$]) 1))))))

(fn cycle-error [parent child]
  (.. "can't put entity " child " under entity " parent ": " parent
      " is inside " child "'s subtree, so the tree would contain itself"))

;; The node an edit gives back, once the checker accepts it.
(fn checked [result]
  (when result.error (fail result.error))
  (let [unstored (collect [k v (pairs result.node)] (when (not= k :id) (values k v)))
        err (check unstored true)]
    (when (not= err "") (fail err)))
  result.node)

(fn edit-one [s parent request ?child]
  (set request.node (store.node s parent))
  (when ?child
    (set request.child (. (store.refs s [?child]) 1)))
  (let [result (edit request)]
    (when (and ?child (not result.error) (store.within? s ?child parent))
      (fail (cycle-error parent ?child)))
    (store.update s [(checked result)])))

(fn replace [s args]
  (let [(words) (parse args {})]
    (expect-words words 1 "replace")
    (let [old (integer (. words 1) "an entity ID")
          places (store.parents s old)]
      (when (root? old)
        (fail (.. "entity " old " is a program's root, which can't be replaced; edit the nodes inside it")))
      (when (= 0 (length places))
        (fail (.. "entity " old " isn't in any tree, so there is nowhere to put its replacement")))
      (let [new (insert-fragment s)
            child (. (store.refs s [new]) 1)
            nodes [] seen {}]
        (each [_ [parent] (ipairs places)]
          (when (not (. seen parent))
            (tset seen parent true)
            (when (store.within? s new parent) (fail (cycle-error parent new)))
            (table.insert nodes (checked (edit {:command "replace" :node (store.node s parent)
                                                : old : child})))))
        (store.update s nodes)
        (print new)))))

(fn insert [s args]
  (let [(words options) (parse args {:--name true})]
    (expect-words words 2 "insert")
    (let [parent (integer (. words 1) "the parent's entity ID")
          position (integer (. words 2) "a position")]
      (store.node s parent)
      (let [new (insert-fragment s)]
        (edit-one s parent {:command "insert-child" : position :name options.name} new)
        (print new)))))

(fn remove [s args]
  (let [(words) (parse args {})]
    (expect-words words 2 "remove")
    (edit-one s (integer (. words 1) "the parent's entity ID")
              {:command "remove-child" :position (integer (. words 2) "a position")})))

(local commands {: find :show show-node :outline outline-node : replace : insert : remove})

(fn main [args]
  (let [command (. args 1)
        rest (fcollect [i 2 (length args)] (. args i))]
    (if (or (= nil command) (= command "help") (= command "--help")) (print usage)
        (= command "programs") (programs)
        (. commands command) ((. commands command) (store.open (environment "ALX_DB")) rest)
        (usage-error (.. "unknown command " command)))))

(let [(ok err) (pcall main arg)]
  (when (not ok)
    (let [known (= (type err) "table")]
      (io.stderr:write "error: " (if known err.message (tostring err)) "\n")
      (os.exit (if known err.code 1)))))
