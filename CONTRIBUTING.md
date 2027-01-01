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
check, linter and formatter, and the tests. `just gate` runs what CI runs: a
clean build, type check, lint, tests, docs, and a check that the README badge
matches `runtime.toml`. CI (`.github/workflows/test.yml`) does not check
formatting, so a format error is caught only on your machine.

## Commits and releases

Commit messages follow
[Conventional Commits](https://www.conventionalcommits.org/). Pull requests are
squash-merged with the pull request title as the subject, so the title follows
it too: `fix:` releases a patch, `feat:` a minor, and `!` or a
`BREAKING CHANGE:` footer a major. Titles such as `ci:`, `docs:` and `chore:`
release nothing. For a changelog entry that needs more than a title, add a
[change file](https://knope.tech/reference/concepts/change-file/) with
`knope document-change`.

[Knope Bot](https://knope.tech/reference/knope-bot-github-app/features/) keeps a
release pull request open with the next version and its changelog. Merging it is
the only approval: the bot tags the commit and creates the GitHub release, then
the `release` workflow runs `just gate` and publishes to Hex.

If that workflow did not start or failed, open Actions → **release** → **Run
workflow** and pick the release's `v*` tag. `main` is accepted too, but may
already hold commits newer than the tag.

To release from a local checkout instead, sign in with `gleam hex authenticate`,
then run this on a clean `main`:

```sh
GITHUB_TOKEN="$(gh auth token)" knope release
```

The `release` workflow ignores releases the bot did not create, so this does not
publish twice. [Knope](https://knope.tech/installation/) is installed
separately, as it is not in `.tool-versions`.

### One-time setup

1. Install [Knope Bot](https://github.com/marketplace/knope-bot) on this
   repository.
2. Create a `hex` environment (Settings → Environments), limited to `main` and
   `v*` tags.
3. On [hex.pm](https://hex.pm/), create an API key that can publish only
   `amber`, and add it to that environment as the secret `HEXPM_API_KEY`.
4. In Settings → General, allow only squash merging, with "Pull request title
   and description" as the commit message.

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

The Deno badge in the [README](README.md) shows the oldest version on which the
tests pass, as recorded in `runtime.toml`. After changing bindings or
dependencies, measure it again:

```sh
just floors
```

This installs Deno versions through [mise](https://mise.jdx.dev/), moves the
minimum up or down as needed, and updates `runtime.toml` and the badge. A
binding that needs a newer Deno raises that minimum, and is a breaking change. A
change to the minimum needs a change file that names the new one: a patch when
it is lowered, a major when it is raised.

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
