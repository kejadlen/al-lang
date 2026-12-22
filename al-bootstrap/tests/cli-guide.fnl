;; The commands in the "Change one of al's own programs" section of
;; docs/guide.md, run as the guide shows them: each block is pasted on its
;; own into a fresh `sh`, from a directory unrelated to the repository, and
;; must still work. The repository is a copy in a temp directory, so the
;; real sources are not edited.
(local h (require :tests.support.harness))
(local {: al-ok : same : has} h)

;; The guide's blocks: the blank-line-separated chunks of its first `sh`
;; fence.
(fn guide-blocks []
  (let [fence (: (h.read (.. h.root "/docs/guide.md")) :match "```sh\n(.-)```")]
    (icollect [block (string.gmatch (.. fence "\n\n") "(.-)\n\n")]
      (when (not= block "") block))))

;; A repository laid out like this one: the justfile, the bootstrap files,
;; and bin/al.
(fn repo-copy [repo]
  (os.execute (.. "mkdir -p " (h.quote-arg (.. repo "/al-bootstrap/programs")) " " (h.quote-arg (.. repo "/bin"))))
  (each [_ file (ipairs ["justfile" "bin/al"])]
    (h.write (.. repo "/" file) (h.read (.. h.root "/" file))))
  (os.execute (.. "chmod +x " (h.quote-arg (.. repo "/bin/al"))))
  (each [_ file (ipairs ["bootstrap.sh" "driver.fnl" "examples.fnl" "run-examples.fnl" "run-cli.fnl"
                         "seed.fnl" "shared.fnl" "show.fnl" "check.fnl" "export.fnl" "outline.fnl" "edit.fnl"
                         "store.fnl" "cli.fnl"
                         "programs/compiler.al.fnl" "programs/shared.al.fnl" "programs/show.al.fnl" "programs/check.al.fnl"
                         "programs/export.al.fnl" "programs/outline.al.fnl" "programs/edit.al.fnl"
                         "programs/store.al.fnl" "programs/cli.al.fnl"])]
    (h.write (.. repo "/al-bootstrap/" file) (h.read (.. h.root "/al-bootstrap/" file))))
  (os.execute (.. "chmod +x " (h.quote-arg (.. repo "/al-bootstrap/bootstrap.sh")))))

;; Runs every block in a fresh `sh` started in CWD, with ENV added.
(fn run-blocks [cwd env]
  (icollect [_ block (ipairs (guide-blocks))]
    (let [argv [:env :-u :AL_REPO]
          _ (each [k v (pairs env)] (table.insert argv (.. k "=" v)))
          _ (each [_ word (ipairs [:sh :-c block])] (table.insert argv word))
          r (h.run argv {: cwd})]
      (assert (= 0 r.code) (.. "block failed:\n" block "\n" r.err))
      r.out)))

;; The blocks edited the length arm's "(length " string, wherever the
;; import put it: the root ID the import printed is the one `tree` was run
;; on, and the line it found is the string node. The reseeded compiler is
;; the edited one compiled by itself, so it spells its own length reads
;; (# ...) too.
(fn assert-edit-took-effect [repo outputs]
  (assert (math.tointeger (tonumber (h.chomp (. outputs 1)))) (. outputs 1))
  (has (. outputs 2) " 1: str \"(length \"")
  (same 1 (length (h.lines (h.chomp (. outputs 2)))))
  (let [compiler (h.read (.. repo "/al-bootstrap/programs/compiler.al.fnl"))
        seed (h.read (.. repo "/al-bootstrap/seed.fnl"))]
    (has compiler ":value \"(# \"}")
    (assert (not (compiler:find "\"(length \"" 1 true)))
    (has seed "\"(# \"")
    (has seed "(# node.children)")
    (assert (not (seed:find "(length " 1 true))))
  (has (. outputs (length outputs)) "is current"))

[["the procedure works from outside the repo, with AL_REPO set"
  #(h.with-temp-dir
    (fn [dir]
      (let [repo (.. dir "/repo") elsewhere (.. dir "/elsewhere")]
        (os.execute (.. "mkdir " (h.quote-arg elsewhere)))
        (repo-copy repo)
        (assert-edit-took-effect repo (run-blocks elsewhere {:AL_REPO repo})))))]

 ["the procedure works from a subdirectory of the repo, without AL_REPO"
  #(h.with-temp-dir
    (fn [dir]
      (let [repo (.. dir "/repo")]
        (repo-copy repo)
        (assert (= 0 (. (h.run [:git :init :-q] {:cwd repo}) :code)))
        (assert-edit-took-effect repo (run-blocks (.. repo "/al-bootstrap/programs") {})))))]

 ["the procedure edits the same node after a node is added to the compiler"
  #(h.with-temp-dir
    (fn [dir]
      (let [repo (.. dir "/repo")
            elsewhere (.. dir "/elsewhere")
            compiler (.. repo "/al-bootstrap/programs/compiler.al.fnl")
            db (.. dir "/shift.db")]
        (os.execute (.. "mkdir " (h.quote-arg elsewhere)))
        (repo-copy repo)
        ;; Add (local unused 7) at the front of the compiler's top-level do,
        ;; which shifts every ID the guide could have hard-coded.
        (let [root (al-ok db :import compiler)
              unused (al-ok db :insert-local :unused (al-ok db :insert-literal :7))]
          (al-ok db :insert-child root :1 unused)
          (h.write compiler (.. (al-ok db :export root) "\n")))
        (let [outputs (run-blocks elsewhere {:AL_REPO repo})]
          (assert (not= "420" (h.chomp (. outputs 1))) "the import shifted the root ID")
          (assert-edit-took-effect repo outputs)
          (has (h.read compiler) "unused")
          (assert (not (: (h.read compiler) :find "\"(length \"" 1 true)))))))]]
