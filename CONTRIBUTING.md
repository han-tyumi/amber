# Contributing

## Prerequisites

- [Deno](https://docs.deno.com/runtime/getting_started/installation/)
- [Erlang](https://www.erlang.org/downloads)
- [Gleam](https://gleam.run/install/)
- [Just](https://just.systems/man/en/installation.html)
- [Lefthook](https://lefthook.dev/#how-to-install-lefthook)
- [Rebar3](https://rebar3.org/docs/getting-started/)
- [Watchexec](https://github.com/watchexec/watchexec#install)

> **Tip:** [mise](https://mise.jdx.dev/getting-started.html) or
> [asdf](https://asdf-vm.com/guide/getting-started.html) install the versions in
> `.tool-versions`.

## Initial setup

```sh
just
```

This installs the git hooks and dependencies, then builds.

## Development

```sh
just watch build test
```

`just --list` shows the other recipes.

## Checks

Before each commit, `lefthook.yml` runs the Gleam check and formatter, the Deno
check, linter and formatter, and the tests.

Before opening a pull request, run the same checks as CI: a clean build, type
checks, lint and tests.

```sh
just gate
```

CI (`.github/workflows/test.yml`) does not check formatting, so a format error
is caught only on your machine.

## Commits and releases

Commit messages follow
[Conventional Commits](https://www.conventionalcommits.org/). Pull requests are
squash-merged with the pull request title as the subject, so the title follows
it too.

The maintainer releases from a clean `main` with `knope release`. The steps are
in `knope.toml`: they push, create the GitHub release and publish to Hex.
[Knope](https://knope.tech/installation/) is installed separately, as it is not
in `.tool-versions`.

## Adding a binding

1. Confirm that the API is stable in the
   [Deno API reference](https://docs.deno.com/api/deno/).
2. Read `deno doc --filter Deno.<name>`.
3. Find what throws: [Throw detection](docs/contributing/throw-detection.md).
4. Pick the shape: [API mapping](docs/contributing/api-mapping.md).
5. Write the Gleam, the FFI and any converter:
   [FFI architecture](docs/contributing/ffi-architecture.md).
6. Write the [doc comments](docs/contributing/doc-comments.md).
7. Test success and every throw condition.
8. Update the API's row in [COVERAGE.md](COVERAGE.md).
9. Run `just format build check test`.

### Deno version

Amber supports Deno 2.2.10 and newer. A binding that needs a newer Deno raises
that minimum in both the README badge and [COVERAGE.md](COVERAGE.md), and is a
breaking change.

## Existing code

Parts of the current API do not follow the pages below:

- Options are lists of `*Option` variants rather than builders.
- Many functions have a `_with` twin.
- Some types, such as the DNS records, sit in a module of their own with one
  consumer.
- Many public items have no doc comment, and modules have no `////` comment.
- Several `fs_file` functions, and `child_process.ref` and
  `child_process.unref`, change the object and return it.
- Some one-argument functions are labeled, such as `serve.addr(of server:)`.
- Most functions with several arguments leave the first one unlabeled, and
  `add_signal_listener` labels its event handler.
- Times are gossamer `Date` values or `Int` seconds rather than Gleam time
  types.
- Promises are gossamer's rather than `gleam_javascript`'s. New bindings keep
  this one: see
  [API mapping](docs/contributing/api-mapping.md#gleam-types-first).

New and reworked bindings follow the pages. A function that joins an existing
family, such as the async twin of a `_sync` function, follows its family until
the family is reshaped. Reshaping is a breaking change and gets its own pull
request.

## Guides

- [API mapping](docs/contributing/api-mapping.md)
- [Builder patterns](docs/contributing/builder-patterns.md)
- [Doc comments](docs/contributing/doc-comments.md)
- [FFI architecture](docs/contributing/ffi-architecture.md)
- [Labels](docs/contributing/labels.md)
- [Module organization](docs/contributing/module-organization.md)
- [Throw detection](docs/contributing/throw-detection.md)
- [Typed variants](docs/contributing/typed-variants.md)
