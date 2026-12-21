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
  each run, without `eval/` and without history, and a second, untouched
  copy whose tools the build and the al arm's tools use. For the text arm
  it renders each program with `al show` into an editable file. For the al
  arm it imports the programs into a store.
- The runner starts the model on a workspace with the arm's editing
  interface, the task's instruction, a budget cap, and a time limit, inside
  a sandbox. It saves the transcript, tokens, and tool calls.
- The build turns either arm's programs into sources in an untouched
  pinned copy and runs `just reseed` there, with only that copy's tools.
  The text arm's files are read as Al trees, so each has to be one form in
  the forms Al has, and the pinned checker has to accept it. The al arm's
  programs are exported from the store. A result that fails any step
  didn't build. Both arms' `just check` and the scoring use the same
  build.
- The judge runs the tests on the built result and writes one result line
  per run. A report tabulates the lines.

Al is self-hosted, which shapes two of these:

- The al arm's tools run from a pinned copy of `al` outside the workspace.
  A broken edit to the CLI or the store would otherwise break the tools
  that could fix it.
- The build reads the text arm's `seed.fnl` as the compiler's source and
  regenerates the seed from it, as it does from the al arm's store. In
  both arms, a changed compiler compiles itself to a fixed point and then
  compiles every other program, so a compiler task means the same thing in
  each.

## Interactions

One run of one task in one arm goes as follows:

1. The builder copies the pinned commit into a new temporary directory
   outside the repository, so the model can't read the hidden tests or the
   reference solutions.
2. The runner starts the model in the copy with the task's instruction.
   Both arms get the same base tools: read, search, edit, and a shell.
   - In the text arm the programs are at `al-bootstrap/NAME.fnl`, laid out
     by fnlfmt, and the `.al.fnl` sources are removed. The model edits
     those files.
   - In the al arm the programs exist only in the store, and the al tools
     are the one way to change them. A text edit to compiled output doesn't
     count, because the build overwrites it from the store.
3. Both arms can run `just check` as often as they like. It builds the
   current programs in a fresh copy of the untouched pinned copy and runs
   the visible tests there. The al arm's check also copies the compiled
   programs into the workspace, so its `bin/al` runs the change as the
   text arm's does.
4. When the model stops, the harness scores the result itself, trusting
   nothing in the run's directory but the programs: the text arm's eight
   files, or the al arm's store and its roots. It builds them in another
   fresh pinned copy, inside the repository's `target/eval`, where the
   sandbox keeps the model out. A result that doesn't build fails, and the
   result line records it.
5. The judge adds the hidden tests to that copy, runs the tests that
   count, skipping the task's drop list from `eval/tasks`, and the runner
   appends a result line. The copy is deleted when scoring ends.
6. The runner moves the run's files to the archive.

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
`drop`, one `FILE: NAME` line each. `just check` and the judge skip those
tests for that task, and scoring reads the list from `eval/tasks`, never
from the run's directory.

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
| `built`      | whether the result is still Al programs that build   |
| `failed`     | the names of the tests that failed                   |
| `tokens_in`  | input tokens across the run                          |
| `tokens_out` | output tokens across the run                         |
| `turns`      | model turns                                          |
| `tool_calls` | tool calls                                           |
| `seconds`    | wall time                                            |
| `cost_usd`   | what the run cost                                    |
| `stopped`    | `success`, `error_max_budget_usd`, or `timeout`      |
| `suspect`    | whether a tool call named something that points at the hidden tests |
| `suspect_matches` | which of those strings the tool calls named     |

A run stopped by its timeout has no `result` event, so its tokens, turns,
and cost read as 0. A session that ended any other way, or never sent a
`result` event, gets no result line: the runner says why and exits 1, and
the run is done again. When a task, arm, and run number appear more than
once, the report counts only the last line.

The suspect strings are `eval/tasks`, `eval-task.fnl`, `al-eval`,
`kejadlen/al-lang`, the repository's path, and the archive's path,
searched for in the input of every tool call.

### Tests that count

The hidden tests count, and so do the existing tests that exercise
behaviour. Four files are left out because they need the `.al.fnl` sources,
which the text arm doesn't have: `bootstrap.fnl`, `programs.fnl`,
`cli-programs.fnl`, and `cli-guide.fnl`. One test in a counted file reads
a source and is left out too: `cli.fnl: show lays a long program out on
several lines`.

Each test file runs in its own process, with a limit of ten minutes. A
file that doesn't load, or whose value isn't a sequence of `[name
function]` pairs, fails as `FILE: (load)`. A process that exits non-zero,
stops before its last test, or prints anything but failures fails as
`FILE: (crash)`, and one that runs out of time as `FILE: (timeout)`.

### Runner

The runner uses Claude Code without a terminal:

```
timeout 45m sandbox-exec -p PROFILE env -i VARS \
  claude --print --bare --setting-sources '' --strict-mcp-config \
  --tools Bash,Read,Edit,Write,Grep,Glob --allowedTools ... \
  --permission-mode dontAsk --model ... --max-budget-usd ... \
  --output-format stream-json --verbose
```

`--bare` and `--setting-sources ''` skip the hooks, plugins, settings, and
instruction files of the machine it runs on, so both arms see only the
workspace. `--tools` makes the six tools the only ones, and `dontAsk` with
`--allowedTools` lets them run without a prompt. `--bare` takes its
credentials only from `ANTHROPIC_API_KEY`, and the runner stops before
building anything when it isn't set. The stream is the run's transcript,
and its last `result` event carries the totals.

There is no real sandbox, so the runner does what is cheap and detects the
rest. The run starts in a new temporary directory. `env -i` leaves the
model only `PATH` (the Nix store and the system directories), `HOME` (an
empty directory in the run), `TERM`, `LANG`, `TMPDIR`, the API key, and for
the al arm `ALX_DB` and `ALX_PINNED`. The `sandbox-exec` profile denies
reading the repository, the archive, other runs' directories, your home
directory, and any `eval/tasks` in the Nix store, where `nix develop`
copies the repository. The model can still use the network. When scoring
ends, the run's prompt, transcript, workspace, store, and score output move
to `$AL_EVAL_RUNS/TASK/ARM/RUN`, by default under `~/.cache/al-eval`.

Each arm's prompt is `eval/prompts/ARM.md`, then `eval/prompts/language.md`,
which lists the forms an Al program can hold, then the task's instruction.
Both arm prompts name the eight programs and say where they are, how to
change them, what `just check` does, that it skips some existing tests,
not to change the tests, to work only in the workspace without the
network, and when to stop. The al arm's workspace keeps the repository's
`docs/guide.md` and adds `docs/alx.md`, the guide to `alx`.

### Run parameters

- Model: Claude Sonnet 5.5. A weaker model is less likely to pass every
  task in both arms, which would leave no gap to measure.
- Five runs per task per arm, 120 runs for 12 tasks.
- A budget of $5 per run, a limit of 45 minutes, and no cap on turns.

With 60 runs per arm, the eval detects only a large gap, roughly 20 points
of pass rate. A smaller difference reads as noise.
