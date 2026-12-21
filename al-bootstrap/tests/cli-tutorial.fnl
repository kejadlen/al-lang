;; docs/tutorial.md, followed exactly: every `$ ` command in its code blocks
;; runs in order, in a fresh directory with bin/al on PATH, and prints what
;; the tutorial shows under it. The last section's commands, which run the
;; repository's bootstrap, are left to bootstrap.fnl.
(local h (require :tests.support.harness))

;; The tutorial's commands, in order, each as {:command :expected}.
(fn steps []
  (let [out []]
    (var in-block false)
    (var current nil)
    (each [_ line (ipairs (h.lines (h.read (.. h.root "/docs/tutorial.md"))))]
      (if (line:find "^```")
          (do (set in-block (not in-block)) (set current nil))
          (and in-block (line:find "^%$ "))
          (do (set current {:command (line:sub 3) :expected []})
              (table.insert out current))
          (and in-block current)
          (table.insert current.expected line)))
    out))

(fn repo-only? [command]
  (or (command:find "^just ") (command:find "al%-bootstrap/")))

[["the tutorial runs as it is written"
  #(h.with-temp-dir
    (fn [dir]
      (let [path (.. h.root "/bin:" (os.getenv "PATH"))
            all (steps)]
        (assert (< 50 (length all)) (.. "found " (length all) " commands"))
        (each [_ {: command : expected} (ipairs all)]
          (when (not (repo-only? command))
            (let [r (h.run [:sh :-c (.. command " 2>&1")] {:cwd dir :env {:PATH path}})]
              (h.same (table.concat expected "\n") (h.chomp r.out) command)))))))]]
