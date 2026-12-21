The checker accepts a `table` node that has an empty string among its
`:keys`. Make it refuse one.

The message is:

```
an empty key: each key in :keys must have at least one character
```

The error is about the `table` node itself, so its path ends at that node,
as it does for a duplicate key. A table with both an empty key and a
duplicate key reports whichever comes first in `:keys`.

`al import` and `al insert-table` run the checker, so both must refuse an
empty key with this message.
