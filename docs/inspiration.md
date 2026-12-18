# Ideas and inspiration

Prior art that bears on Al's design, and what each one suggests for it. Entries
are grouped by the part of Al they inform. Add to this freely; prune what stops
being relevant.

## Likely directions

These are where Al will probably go:

- Fennel as the intermediate language, Lua as the runtime. `show` already prints
  S-expressions, and Fennel is a Lisp that compiles to Lua. See the
  [bootstrap design](plans/2026-12-18-bootstrap-design.md).
- Merkle IDs, so a node's ID is a hash over its own content and its children's
  IDs. See [Git's object model](#gits-object-model).
- d3j for diffing. d3j is a three-way merge tool for Java programs, described in
  an ASE 2025 paper. A three-way merge diffs each side against the common base
  before combining them, so its tree matching applies to diffing too.
- Types, at some point. Al is dynamically typed for now. Hazel's typed holes
  show one way types and incomplete programs can work together.

## Storing code as data

### Unison

[Unison][unison] stores a codebase as hashed syntax trees in a database instead
of text files. A definition's identity is the hash of its content, and names are
metadata pointing at hashes. Renaming is free, and two versions of a dependency
can coexist because they have different hashes.

[unison]: https://www.unison-lang.org/

For Al: keep names in their own component table, separate from the hashed node.
This also bears on the open question of how to hash: Unison hashes a definition
by its structure, not its storage ID.

### Git's object model

Git stores blobs and trees as a Merkle DAG: each tree's hash covers the hashes
of its children, so identical subtrees are stored once and any change bubbles
up to the root.

For Al: hash leaves first, then each parent over its operator and its children's
hashes. Identical subexpressions deduplicate for free, and comparing two root
hashes answers "did anything change?" in one step.

### Datomic

[Datomic][datomic] is a database of immutable facts. Nothing is updated in
place; every write adds facts with a transaction, so any past state of the
database can be queried.

[datomic]: https://www.datomic.com/

For Al: if nodes are never mutated, history is just the set of roots that
existed at each point. "What did this function look like last week?" becomes a
query rather than a version-control operation.

### Smalltalk images

Smalltalk programs, such as those in [Pharo][pharo], live in an image, a
snapshot of live objects, rather than in source files. Developers navigate code
through class and method browsers, never a file tree.

[pharo]: https://pharo.org/

For Al: the SQLite database plays the role of the image. The visualizer can
borrow Smalltalk's browsers, which organize code by meaning instead of by where
it was written.

## Editing without syntax errors

### Hazel

[Hazel][hazel] is a live functional programming environment where every edit
state is a well-formed program. Missing pieces are typed holes, and the
evaluator runs around them, producing partial results.

[hazel]: https://hazel.org/

For Al: holes are an alternative to the current rule that every write must
produce a complete tree. An LLM could insert a skeleton with holes, then fill
them in, and `eval` could still report what it knows.

### JetBrains MPS

[MPS][mps] is a projectional editor: the AST is the stored artifact, and the
editor renders it as text, tables, or diagrams. Users edit the projection, and
the editor edits the tree.

[mps]: https://www.jetbrains.com/mps/

For Al: `show` is a projection. There can be more than one, such as
S-expressions for debugging, infix for readers, or a tree diagram, all from the
same nodes.

### Darklang

[Darklang][dark]'s original editor was structured: users could only make edits
that kept the program valid, so syntax errors couldn't exist.

[dark]: https://darklang.com/

For Al: Al takes the same guarantee and gives it to LLMs instead of humans,
which removes the main complaint about structured editors, that they're awkward
to type in.

## Querying and viewing code

### CodeQL

[CodeQL][codeql] extracts a codebase into a relational database and lets users
query it with a Datalog-like language, for example to find every call to a
function with an unchecked argument.

[codeql]: https://codeql.github.com/

For Al: the AST is already relational. Analyses like "find every division whose
divisor might be zero" can be SQL queries, with no extraction step.

### Difftastic

[Difftastic][difftastic] diffs files by syntax tree instead of by line, so
reformatting produces no diff and moved expressions show as moves.

[difftastic]: https://difftastic.wilfred.me.uk/

For Al: structural diffs are native, since there's no text to reformat.
Difftastic's output is a reference for how to present a tree diff to a human.

### Code Bubbles

Code Bubbles was a research IDE from Brown University that showed functions as
floating bubbles grouped into working sets, rather than as files in tabs.

For Al: this is close to the planned visualizer, which builds a subgraph view
around the nodes a reader cares about.
