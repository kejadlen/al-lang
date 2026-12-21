# Eval design

## Goal

Find out whether an LLM changes Al programs more reliably through the store
than by editing Fennel text. Al's premise is that it does, and nothing has
measured it. The eval gives one model the same tasks in two arms, one that
edits text and one that edits the store, and compares how often each arm's
result passes the task's tests.

The thesis holds if the store arm passes more tasks. Tokens and tool calls
are recorded, and they don't decide it.

## Capabilities

1. A task set of about 12 tasks against one pinned commit. Each task is an
   instruction and hidden tests, and it starts from the pinned programs. The
   set is frozen before the store arm's tools are designed, so the tools
   can't be shaped to the tasks.
2. Three kinds of task: a fix inside one program, a change that crosses
   programs (such as a new node kind), and a change to a shared helper,
   which has to land in every copy.
3. Two arms with the same model, instruction, and budget. The text arm
   edits the programs as `al show` prints them. The al arm edits the store
   through tools made for a model to call.
4. A judge that runs the hidden tests and the existing behaviour tests on
   each arm's result, and passes or fails the run.
5. Several runs per task per arm, each recording pass or fail, tokens, tool
   calls, and the transcript.
6. A report of the pass rate per task and per arm.

Out of scope: writing programs from scratch, models other than the one
named under [Run parameters](#run-parameters), an arm on today's `al` CLI,
and the al arm's tools, which get their own design once the tasks are
frozen.

## Components

Everything lives under `eval/`:

- A task: a directory with the instruction, the hidden tests, and a
  reference solution.
- The task check proves a task is sound: its hidden tests fail on the
  pinned commit and pass on the reference solution. A task that fails the
  check doesn't enter the set.
- The workspace builder makes a fresh copy of the pinned repository for
  each run, without `eval/` and without history. For the text arm it
  renders each program with `al show` into an editable file. For the al arm
  it imports the programs into a store.
- The runner starts the model on a workspace with the arm's editing
  interface, the task's instruction, and a budget cap. It saves the
  transcript, tokens, and tool calls.
- The normalizer turns either arm's result into the compiled
  `al-bootstrap/NAME.fnl` files. The text arm's files are used as edited.
  The al arm's store is exported and reseeded.
- The judge runs the tests on the normalized result in a clean copy and
  writes one result line per run. A report tabulates the lines.

Al is self-hosted, which shapes two of these:

- The al arm's tools run from a pinned copy of `al` outside the workspace.
  A broken edit to the CLI or the store would otherwise break the tools
  that could fix it.
- A compiler task differs by arm. In the al arm a changed compiler
  recompiles every program. In the text arm the other programs are text
  that no compiler touches. The hidden tests judge behaviour, so both arms
  are scored the same way.

## Interactions

One run of one task in one arm goes as follows:

1. The builder copies the pinned commit to a directory outside the
   repository, so the model can't read the hidden tests or the reference
   solutions.
2. The runner starts the model in the copy with the task's instruction.
   Both arms get the same base tools: read, search, edit, and a shell.
   - In the text arm the programs are at `al-bootstrap/NAME.fnl`, laid out
     by fnlfmt, and the `.al.fnl` sources are removed. The model edits
     those files.
   - In the al arm the programs exist only in the store, and the al tools
     are the one way to change them. A text edit to compiled output doesn't
     count, because the build overwrites it from the store.
3. Both arms can run `just check` as often as they like. It builds if the
   arm needs to (export and reseed for the al arm, nothing for the text
   arm) and runs the visible tests.
4. When the model stops, the harness runs the normalizer itself, without
   relying on the model's last build. A result that doesn't build fails,
   and the result line records why.
5. The judge copies the pinned commit again, adds the normalized `.fnl`
   files and the hidden tests, runs them with `al-bootstrap/tests/run.fnl`,
   and appends a result line.

## Contracts

### Task

```
eval/tasks/NAME/
  task.md      the instruction, given to the model word for word
  tests.fnl    the hidden tests, a sequence of [name function] pairs
  solution/    the reference solution: the changed programs/*.al.fnl files
  drop         optional: the existing tests the task makes obsolete
```

A task that changes output an existing test asserts names that test in
`drop`, one `FILE: NAME` line each. Those tests are removed from the
workspace and skipped by the judge for that task.

`eval/pin` holds the pinned commit's ID for the whole set.

`eval/bin/check-task NAME` is the task check. `eval/bin/program` shows a
program as Fennel and reads edited Fennel back as a source, which is how a
reference solution is written.

### Result line

Each run appends one JSON object to `target/eval/results.jsonl`:

| Field        | Meaning                                              |
|--------------|------------------------------------------------------|
| `task`       | the task directory's name                            |
| `arm`        | `"text"` or `"al"`                                   |
| `run`        | the run's number, from 1                             |
| `pass`       | whether the result built and every counted test passed |
| `built`      | whether the normalizer produced loadable programs    |
| `failed`     | the names of the tests that failed                   |
| `tokens_in`  | input tokens across the run                          |
| `tokens_out` | output tokens across the run                         |
| `turns`      | model turns                                          |
| `tool_calls` | tool calls                                           |
| `seconds`    | wall time                                            |
| `cost_usd`   | what the run cost                                    |

### Tests that count

The hidden tests count, and so do the existing tests that exercise
behaviour. Four files are left out because they need the `.al.fnl` sources,
which the text arm doesn't have: `bootstrap.fnl`, `programs.fnl`,
`cli-programs.fnl`, and `cli-guide.fnl`. Any single test in another file
that reads a source is left out too, and listed here when the judge is
built.

### Runner

The runner uses Claude Code without a terminal:

```
claude -p --bare --strict-mcp-config --tools ... --model ... \
  --max-budget-usd ... --output-format json
```

`--bare` skips the hooks, plugins, and instruction files of the machine it
runs on, so both arms see only the workspace.

### Run parameters

- Model: Claude Sonnet 5.5. A weaker model is less likely to pass every
  task in both arms, which would leave no gap to measure.
- Five runs per task per arm, 120 runs for 12 tasks.
- A budget of $5 per run, and no cap on turns.

With 60 runs per arm, the eval detects only a large gap, roughly 20 points
of pass rate. A smaller difference reads as noise.
