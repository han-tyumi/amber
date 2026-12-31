# Doc Comments

Every public item has a `///` comment and every module has a `////` comment, of
at least one sentence. They are what Hexdocs shows.

## Placement

```gleam
//// Bindings for `Deno.env`.

import amber/error.{type Error}

/// Deletes an environment variable. Mutates the process environment.
///
@external(javascript, "./env.ffi.mjs", "delete_")
pub fn delete(key: String) -> Result(Nil, Error)
```

- The `////` module comment goes at the top of the file.
- Leave a blank line before each `///` block.
- End each block with an empty `///` line.
- Put the comment above the `@external` attribute.
- A record field or variant takes its own comment above it.

## Voice

- Start a function's comment with a present-tense verb: "Returns", "Creates".
- Start a type's or field's comment with a noun phrase. A type bound to a
  JavaScript object reads "A JavaScript `X`, ...".
- One or two sentences first. Add more only for what a caller would get wrong.
- Sentence case, American spelling, "JavaScript" spelled out.
- Put Gleam names and values in backticks: `None`, `Error(NotFound)`. Ordinary
  terms such as UTF-8 take none. Write ranges with an en dash, such as 0–255.
- Describe Gleam values in Gleam terms, not as `undefined` or `null`.
- Describe behavior, not how it is implemented.
- No `@param` tags.

## What to say

- **Errors.** Say when each one happens, in prose: "Returns `Error(NotFound)` if
  the path does not exist." Name only causes you have confirmed. See
  [Throw detection](./throw-detection.md).
- **Absence.** Say when a function returns `None` or `Error(Nil)`.
- **Permissions.** Name the permission the API needs, such as `--allow-read`.
- **Mutation.** Say what the call changes: a file, the process environment, the
  object passed in.
- **Panics.** State the condition.

## Examples

Add an `## Examples` section where the call is not obvious:

````gleam
/// Checks if `stdin` is a TTY (terminal).
///
/// ## Examples
///
/// ```gleam
/// // This example is system and context specific
/// stdin.is_terminal() // True
/// ```
///
````

## Cross-references

| Target               | Link                                           |
| -------------------- | ---------------------------------------------- |
| Same module          | ``[`name`](#name)``                            |
| Another amber module | ``[`module.name`](./module.html#name)``        |
| Another package      | Its page on [hexdocs.pm](https://hexdocs.pm/). |
| A Deno API           | Its entry in the [Deno API reference][deno]    |

A module path is relative to the current page, so from `amber` the `env` module
is `./amber/env.html`.

[deno]: https://docs.deno.com/api/deno/

## Callouts

Use `> **Note**` or `> **Warning**` for something a caller must not miss.
