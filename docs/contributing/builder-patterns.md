# Builder Patterns

New bindings set options with builders, not with a list of option variants. A
builder has one setter per field, so a setting cannot be given two meanings at
once, and there is no second `_with` function beside the bare one.

The examples on this page are illustrations of the target shape: the builder
functions in them do not exist. Much of the current API takes lists of options.
See [Existing code](../../CONTRIBUTING.md#existing-code).

## Three shapes

**Single function.** Every argument is essential. No builder.

```gleam
amber.rename_sync(from: old_path, to: new_path)
```

**Record builder.** A plain options record that the caller makes once and can
reuse. `new()` gives the defaults and `set_<field>` changes one field. The one
function that uses it takes it as an argument.

```gleam
let options =
  write_file.new()
  |> write_file.set_append(True)

amber.write_file_sync(to: path, contents: data, with: options)
```

**Opaque builder.** The thing being configured only exists once it is finished.
`with_<field>` changes a `Builder`, and `build` or a verb that says what happens
turns it into the result.

```gleam
command.new("git")
|> command.with_args(["status"])
|> command.with_cwd(repository)
|> command.build
|> command.spawn
```

## Choosing

1. Is every argument essential? Use a single function.
2. Is the result an opaque object, such as `Command` or `HttpServer`? Use an
   opaque builder. A required argument, such as a server's handler, goes to
   `new` or to the finishing function.
3. Otherwise use a record builder.

`command.new_with` and `serve.serve_with` take lists today. Under this tree both
would be opaque builders.

## Setters

- One setter per field, with no matching variant list.
- Name the parameter for what it means, such as `directory`, not `value`.
- A callback setter is named for its event, such as `with_on_listen` or
  `set_on_listen`, and takes the callback without a label.

## Placement

Options for a top-level `amber` function live in a module named for that
function, without `_sync`, such as `amber/write_file`: `amber` cannot hold two
`new` functions. Functions of one family, such as `resolve_dns` and its
variants, share one. A builder for a function in any other module lives in that
module. See [Module organization](./module-organization.md).
