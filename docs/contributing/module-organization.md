# Module Organization

The top-level `Deno.*` functions live in `amber` (`src/amber.gleam`). A Deno
object or namespace has its own module, such as `amber/fs_file` or `amber/env`.

## Keep a type with its consumer

A type lives in the module that uses it. A record only one function returns, or
the options only one function takes, goes beside that function.

Split a type into its own module only when:

- two or more unrelated modules share it,
- it has a meaningful API of its own,
- it holds the options of a top-level `amber` function (see
  [Builder patterns](./builder-patterns.md#placement)), or
- leaving it in place would make an import cycle.

`amber/net_addr` is a justified split: listeners, connections and the server all
use it. So is `amber/write_file`, which holds the options of a top-level
function. Some of amber's other one-type modules, such as `amber/mx_record`,
have a single consumer and none of these reasons. They are not a pattern to
copy. See [Existing code](../../CONTRIBUTING.md#existing-code).

## Submodules

Nest a module under another only when its values are obtained exclusively
through the parent, as `amber/serve/serve_handler_info` is from a server's
handler. A type that both the parent and a submodule need belongs in the parent.

## Constraints

- Gleam imports cannot form a cycle.
- Two types in one module cannot share a constructor name.
- A module's name says what is in it, without repeating its parent in the names
  of its functions: `env.get`, not `env.get_env`.
