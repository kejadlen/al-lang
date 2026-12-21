;; Helpers for the Fennel tests that run commands: `bin/al`, `fennel`, `sh`,
;; and `bootstrap.sh`, each as a subprocess, as a user would.
(local fennel (require :fennel))

(fn quote-arg [s] (.. "'" (pick-values 1 (string.gsub s "'" "'\\''")) "'"))

(fn read [path]
  (case (io.open path "rb")
    f (let [text (f:read "a")] (f:close) text)))

(fn write [path text]
  (let [f (assert (io.open path "wb"))] (f:write text) (f:close)))

(fn exists? [path] (not= nil (read path)))

(fn shell-line [command]
  (let [p (io.popen command) line (p:read "l")] (p:close) line))

;; The repository: three levels up from this file.
(local root
  (let [source (: (. (debug.getinfo 1 "S") :source) :sub 2)
        dir (or (source:match "^(.*)/[^/]*$") ".")]
    (shell-line (.. "cd " (quote-arg dir) "/../../.. && pwd"))))

(local al-path (.. root "/bin/al"))

;; Runs ARGV, a sequence of words, and returns {:out :err :code}. OPTS may
;; give :stdin text, a :cwd, and :env, a table of variables to set.
(fn run [argv ?opts]
  (let [opts (or ?opts {})
        err-file (os.tmpname)
        in-file (when opts.stdin (doto (os.tmpname) (write opts.stdin)))
        env (icollect [k v (pairs (or opts.env {}))] (.. k "=" (quote-arg v)))
        command (.. (if opts.cwd (.. "cd " (quote-arg opts.cwd) " && ") "")
                    (if (next env) (.. "env " (table.concat env " ") " ") "")
                    (table.concat (icollect [_ word (ipairs argv)] (quote-arg word)) " ")
                    " <" (quote-arg (or in-file "/dev/null"))
                    " 2>" (quote-arg err-file))
        p (io.popen command)
        out (p:read "a")
        (_ _ code) (p:close)
        err (read err-file)]
    (os.remove err-file)
    (when in-file (os.remove in-file))
    {: out : err : code}))

(fn chomp [s] (pick-values 1 (s:gsub "\n$" "")))

(fn describe [argv] (table.concat argv " "))

;; `al --db DB ARGS...`, as {:out :err :code}. A table as the last argument
;; is OPTS for `run`.
(fn al [db ...]
  (let [args [...]
        opts (if (= :table (type (. args (length args)))) (table.remove args) {})
        argv (if db [al-path "--db" db] [al-path])]
    (each [_ a (ipairs args)] (table.insert argv a))
    (doto (run argv opts) (tset :argv argv))))

;; `al` that must succeed; its stdout without the final newline.
(fn al-ok [db ...]
  (let [r (al db ...)]
    (assert (= 0 r.code) (.. (describe r.argv) "\n" r.err))
    (chomp r.out)))

;; `al` that must fail; its stderr.
(fn al-err [db ...]
  (let [r (al db ...)]
    (assert (not= 0 r.code) (.. (describe r.argv) " succeeded:\n" r.out))
    r.err))

;; Evaluates Fennel source in this process and returns what it prints and
;; then its values, as `fennel --eval` would print them.
(fn evaluate [source]
  (let [lines []
        show (fn [...]
               (table.concat (fcollect [i 1 (select :# ...)] (tostring (select i ...))) "\t"))
        old _G.print]
    (set _G.print (fn [...] (table.insert lines (show ...))))
    (let [results (table.pack (pcall fennel.eval source {:env _G}))]
      (set _G.print old)
      (assert (. results 1) (.. source "\n" (tostring (. results 2))))
      (when (< 1 results.n)
        (table.insert lines (show (table.unpack results 2 results.n))))
      (table.concat lines "\n"))))

(fn lines [text] (icollect [line (string.gmatch (.. text "\n") "([^\n]*)\n")] line))

;; The error Fennel raises compiling or running SOURCE, which must fail.
(fn evaluate-error [source]
  (let [(ok err) (pcall fennel.eval source {:env _G})]
    (assert (not ok) (.. source " ran"))
    (tostring err)))

;; The lines NEW adds to OLD, sorted, or nil when NEW drops or changes a
;; line of OLD: what a line diff of the two shows as added, with nothing
;; removed.
(fn added-lines [old new]
  (let [old (lines old) added []]
    (var i 1)
    (each [_ line (ipairs (lines new))]
      (if (= line (. old i)) (set i (+ i 1)) (table.insert added line)))
    (table.sort added)
    (when (> i (length old)) added)))

(fn same [expected actual ?what]
  (when (if (and (= :table (type expected)) (= :table (type actual)))
            (not= (fennel.view expected) (fennel.view actual))
            (not= expected actual))
    (error (.. (or ?what "") "\nexpected: " (fennel.view expected) "\n     got: " (fennel.view actual)) 2)))

(fn has [text needle ?what]
  (when (not (text:find needle 1 true))
    (error (.. (or ?what "") "\nexpected to find: " needle "\nin: " text) 2)))

(fn first-word [line] (line:match "^%s*(%S+)"))

;; The ID on the one line of TEXT that ends with SUFFIX.
(fn id-ending [text suffix]
  (let [found (icollect [_ line (ipairs (lines text))]
                (when (= suffix (line:sub (- (length suffix)))) line))]
    (assert (= 1 (length found)) (.. "expected one line ending " suffix " in:\n" text))
    (first-word (. found 1))))

;; The ID on the one line of TEXT that contains NEEDLE.
(fn id-containing [text needle]
  (let [found (icollect [_ line (ipairs (lines text))]
                (when (line:find needle 1 true) line))]
    (assert (= 1 (length found)) (.. "expected one line with " needle " in:\n" text))
    (first-word (. found 1))))

;; TEXT laid out by fnlfmt, as `al export` and `al show` print it, without
;; its final newline.
(fn fnlfmt [text]
  (let [path (os.tmpname)]
    (write path text)
    (let [r (run [:fnlfmt path])]
      (os.remove path)
      (assert (= 0 r.code) r.err)
      (pick-values 1 (r.out:gsub "\n+$" "")))))

;; Every node of TREE, a tree as data, root first.
(fn nodes [tree]
  (let [out [tree]]
    (each [_ child (ipairs (or tree.children []))]
      (each [_ n (ipairs (nodes child))] (table.insert out n)))
    out))

;; Calls (f dir) with a fresh temp directory, removing it after.
(fn with-temp-dir [f]
  (let [dir (shell-line "mktemp -d")
        (ok err) (xpcall #(f dir) debug.traceback)]
    (os.execute (.. "rm -rf " (quote-arg dir)))
    (when (not ok) (error err 0))))

;; Calls (f db) with a database path in a fresh temp directory.
(fn with-db [f] (with-temp-dir #(f (.. $1 "/test.db"))))

{: root : al-path : quote-arg : read : write : exists? : run : al : al-ok : al-err
 : evaluate : evaluate-error : added-lines : same : has : lines : first-word : id-ending : id-containing
 : with-temp-dir : with-db : chomp : fnlfmt : nodes}
