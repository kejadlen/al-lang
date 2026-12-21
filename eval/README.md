# The eval

Measures whether a model changes Al programs more reliably through the
store than by editing Fennel text. The [eval design](../docs/plans/2026-12-21-eval-design.md)
says what it measures and why, and the [alx design](../docs/plans/2026-12-21-alx-design.md)
covers the store arm's tools. This page shows how to run it.

Run every command from the repository's root, in the dev shell (`nix
develop`). They also need `jj`, `jq`, and the `claude` command, and a run
needs macOS for `sandbox-exec` and `ANTHROPIC_API_KEY` for the model.

## Check the tasks

Each task in `tasks/` has an instruction (`task.md`), hidden tests
(`tests.fnl`), a reference solution (`solution/`), and sometimes a `drop`
file naming the existing tests it makes obsolete.

```sh
eval/bin/check-task NAME   # the hidden tests fail on the pin and pass on the solution
eval/bin/check-arms NAME   # each arm's pipeline scores the pin and the solution as it should
```

`check-arms` also checks that a text file with a macro or a second
top-level form doesn't build, and that the drop list in a run's directory
doesn't change the score. Run both after changing a task or the harness.
Each takes several minutes.

## Run the eval

One run is one task in one arm:

```sh
eval/bin/run checker-empty-key text 1
eval/bin/run checker-empty-key al 1
```

A run builds a workspace in a new temporary directory, starts the model in
it, scores what the model leaves, appends a line to
`target/eval/results.jsonl`, and prints that line. Each run costs up to its
budget, $5 unless `AL_EVAL_BUDGET` says otherwise, and stops after 45
minutes unless `AL_EVAL_TIMEOUT` gives another number of minutes. A run
stopped by its budget or its timeout is scored like any other.

The model runs shell commands on your machine, under `sandbox-exec`. The
sandbox stops it reading this repository, the run archive, `eval/tasks`
in the copies of this repository that `nix develop` leaves in the Nix
store, other runs' directories, and your home directory. Its environment holds only `PATH`, `HOME` (an empty directory
in the run), `TERM`, `LANG`, `TMPDIR`, the API key, and for the al arm
`ALX_DB` and `ALX_PINNED`. It can still use the network. A result line
with `"suspect": true` means the model's tool calls named a path or string
that points at the hidden tests; `suspect_matches` lists which.

When the session never got going, such as when every API call failed,
`run` writes no result line, says why, and exits 1. Run it again.

To run the whole set, five runs per task per arm:

```sh
for run in 1 2 3 4 5; do
  for task in $(ls eval/tasks); do
    for arm in text al; do
      eval/bin/run "$task" "$arm" "$run"
    done
  done
done
```

`eval/bin/report` prints each arm's pass count per task, the totals, and
each arm's mean cost and tool calls. A run done again counts once, as its
last line.

## Read a run

When a run ends, its files move to `~/.cache/al-eval/TASK/ARM/RUN`, or
under `$AL_EVAL_RUNS` when it is set:

| File               | Holds                                              |
|--------------------|----------------------------------------------------|
| `prompt.md`        | what the model was told                            |
| `transcript.jsonl` | everything the model did                           |
| `claude.err`       | what `claude` printed to stderr                    |
| `ws/`              | the workspace as the model left it                 |
| `store/`           | al arm: the store as the model left it             |
| `score.out`        | whether it built, and the failed tests             |
| `score.err`        | the failed tests' errors, or why it didn't build   |
| `result.json`      | the run's result line                              |

## Write a task

`eval/bin/program show SOURCE.al.fnl` prints a program as Fennel, and
`eval/bin/program read FILE.fnl` reads edited Fennel back as a source.
Write the reference solution that way, then run both checks.

The task set is frozen. A new task changes what the eval measures, so
record why in the eval design before adding one.
