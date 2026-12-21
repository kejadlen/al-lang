`al show` and `al compile` take exactly one entity ID. Make each take one or
more IDs and print every entity's output in the order the IDs are given.

Each entity prints exactly as it does today for a single ID: for `show`, its
own text laid out by fnlfmt on its own, then a newline; for `compile`, its
compiled Fennel, then a newline. Nothing else goes between them, so
`al show 3 5` prints what `al show 3` prints followed by what `al show 5`
prints. With one ID the output is unchanged. An ID given twice prints twice.

The IDs are handled one at a time, in order. If an ID doesn't exist, the
command fails at that ID as it does today for a missing entity: it writes
`error: entity not found: ID` to stderr and exits with status 1. The output
of the IDs before it has already been printed, and the IDs after it are not
printed.

With no ID, the command is a usage error, as other commands that take one or
more values are, and the missing argument is named `<ENTITY_ID>...`.

`al help show` and `al help compile` describe the new argument. Each one's
usage line is

```
Usage: al --db <FILE> show <ENTITY_ID>...
```

(with `compile` in place of `show` for `al help compile`), and its
arguments section is

```
Arguments:
  <ENTITY_ID>...  The roots of the programs, printed in this order
```

Other commands that take an entity ID, such as `al tree`, still take
exactly one.
