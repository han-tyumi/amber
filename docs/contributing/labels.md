# Labels

Label every parameter of a function with more than one argument, so a call reads
as a phrase:

```gleam
amber.link_sync(from: target, to: link)
amber.rename_sync(from: old_path, to: new_path)
```

## When to skip the label

- The function has one argument: `env.get(key)`. This covers predicates,
  constructors such as `command.new("git")`, and verbs whose sentence is already
  complete.
- The function is a record builder's setter: `set_<field>(options, value)`.
- The argument is an event handler on a builder or a registration function.

## Choosing a label

| The argument is                   | Label                 |
| --------------------------------- | --------------------- |
| A destination or a new value      | `to`                  |
| A source                          | `from`                |
| A buffer or container to fill     | `into`                |
| A collection or scope searched    | `in`                  |
| A setting or extra input          | `with`                |
| A value the operation goes by     | `by`                  |
| A value used as a limit           | `up_to`               |
| A starting position               | `at_index`            |
| A base for a relative path or URL | `relative_to`         |
| A function run on the subject     | `apply`               |
| A function run for each item      | `run`                 |
| A predicate                       | `satisfying`          |
| A name                            | `named`               |
| Anything else                     | A noun for what it is |

A noun that is already clear labels itself: `exclusive exclusive: Bool`. Do not
repeat the function name in the label.

## Callbacks

A callback is the last argument, so it can be written with `use`:

```gleam
use process <- child_process.using(process)
```

`child_process.using` labels it `apply`, and `fs_watcher.iterate_async` labels
it `run`. A callback that only performs side effects has the type `fn(x) -> a`.
An event handler takes none.
