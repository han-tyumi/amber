# amber

Gleam bindings for [Deno](https://deno.com/)'s runtime APIs. The only target is
JavaScript, and the only runtime is Deno. [README.md](README.md) introduces the
library and [COVERAGE.md](COVERAGE.md) lists what is bound.

## Philosophy

- **Gleam first.** Follow Gleam ecosystem conventions before JavaScript ones,
  and use the ecosystem's types where they cover the domain.
- **No crashes through the API.** Nothing that can throw or reject reaches the
  caller unhandled. Most calls return a `Result`, converted at the FFI boundary;
  [Throw detection](docs/contributing/throw-detection.md) gives the exceptions.
  There are no unsafe variants.
- **No aliases.** One name per operation.
- **Builders over option lists**, for new bindings.
- **Keep lower-level JavaScript types**, such as `Uint8Array`, where they add
  something.
- **No web APIs here.** They belong in
  [gossamer](https://github.com/han-tyumi/gossamer), and amber's signatures use
  gossamer's types. The Deno-specific globals in `amber/global_this` are not web
  APIs to move: see [COVERAGE.md](COVERAGE.md).
- **Stable Deno APIs only.**

Much of the current API predates these rules. Before copying nearby code, read
[Existing code](CONTRIBUTING.md#existing-code).

## Commands

| Command                 | Does                                     |
| ----------------------- | ---------------------------------------- |
| `just`                  | Installs hooks and dependencies, builds. |
| `just build`            | Builds the FFI and the Gleam.            |
| `just check`            | Type-checks the TypeScript.              |
| `just test`             | Runs the tests.                          |
| `just gate`             | Everything CI and a release require.     |
| `just format`           | Formats TypeScript, docs and Gleam.      |
| `just docs`             | Builds the Gleam docs.                   |
| `just clean`            | Removes build output.                    |
| `just watch build test` | Rebuilds and tests on change.            |

Run `just build` before `just check` or `just test`: `just check` reads `build/`
through `$/` imports, and `just test` loads the `.ffi.mjs` bundles the build
writes.

`knope release` and `just publish` are the maintainer's; an agent never runs
them.

## See also

- [CONTRIBUTING.md](CONTRIBUTING.md): setup, commits, and the steps for adding a
  binding.
- [API mapping](docs/contributing/api-mapping.md): when shaping a Deno member as
  Gleam.
- [Throw detection](docs/contributing/throw-detection.md): when choosing whether
  a call returns a `Result`.
- [FFI architecture](docs/contributing/ffi-architecture.md): when writing
  TypeScript or changing the build.
- [Builder patterns](docs/contributing/builder-patterns.md): when an API has
  optional settings.
- [Typed variants](docs/contributing/typed-variants.md): when one API seems to
  need two functions.
- [Labels](docs/contributing/labels.md): when naming arguments.
- [Module organization](docs/contributing/module-organization.md): when placing
  a type or adding a module.
- [Doc comments](docs/contributing/doc-comments.md): when documenting a public
  item.
