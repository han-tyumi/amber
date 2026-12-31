# Amber 🧡

[![Package Version](https://img.shields.io/hexpm/v/amber?color=F09000)](https://hex.pm/packages/amber)
[![Hex Docs](https://img.shields.io/badge/hex-docs-ffaff3)](https://hexdocs.pm/amber/)
[![Deno >= 2.2.10](https://img.shields.io/badge/deno-%3E%3D%202.2.10-blue?logo=deno)](https://deno.com/)

✨🦕 [Deno](https://deno.com/) Bindings For [Gleam](https://gleam.run/) 🧡

## Installation

```sh
gleam add amber
```

Amber only supports the JavaScript target using the Deno runtime.

The following configuration should be used in your `gleam.toml`.

```toml
target = "javascript"

[javascript]
runtime = "deno"
```

## Usage

```gleam
import amber
import gossamer/text_encoder

pub fn main() {
  let assert Ok(_) =
    amber.write_file_sync(
      to: "amber.txt",
      contents: text_encoder.encode("deno bindings for gleam"),
    )
}
```

Further documentation can be found at <https://hexdocs.pm/amber>.

## Contributing

### Prerequisites

- [Deno](https://docs.deno.com/runtime/getting_started/installation/)
- [Erlang](https://www.erlang.org/downloads)
- [Gleam](https://gleam.run/install/)
- [Just](https://just.systems/man/en/installation.html)
- [Lefthook](https://lefthook.dev/#how-to-install-lefthook)
- [Rebar3](https://rebar3.org/docs/getting-started/)
- [Watchexec](https://github.com/watchexec/watchexec#install)

_Tip_: These can also be installed via
[mise](https://mise.jdx.dev/getting-started.html) or
[asdf](https://asdf-vm.com/guide/getting-started.html), which read from
`.tool-versions`.

### Initial Setup

```sh
just
```

### Development

```sh
just watch build test
```

`just gate` runs what CI runs: a clean build, type check, lint, tests, docs, and
a check that the README badge matches `runtime.toml`.

### Minimum Deno Version

The Deno badge above shows the oldest version on which the tests pass, as
recorded in `runtime.toml`. After changing bindings or dependencies, measure it
again:

```sh
just floors
```

This installs Deno versions through [mise](https://mise.jdx.dev/), moves the
minimum up or down as needed, and updates `runtime.toml` and the badge. A change
to the minimum needs a
[change file](https://knope.tech/reference/concepts/change-file/) that names the
new one: a patch when it is lowered, a minor when it is raised.

### Releases

Pull requests are squash-merged, so each title becomes a commit on `main`. Write
it as a [Conventional Commit](https://www.conventionalcommits.org/): `fix:`
releases a patch, `feat:` a minor, and `!` or a `BREAKING CHANGE:` footer a
major. Titles such as `ci:`, `docs:` and `chore:` release nothing. For a
changelog entry that needs more than a title, add a change file with
`knope document-change`.

[Knope Bot](https://knope.tech/reference/knope-bot-github-app/features/) keeps a
release pull request open with the next version and its changelog. Merging it is
the only approval: the bot tags the commit and creates the GitHub release, then
the `release` workflow runs `just gate` and publishes to Hex.

If that workflow did not start or failed, open Actions → **release** → **Run
workflow** and pick the release's `v*` tag. `main` is accepted too, but may
already hold commits newer than the tag.

To release from a local checkout instead, sign in with `gleam hex authenticate`,
then run this on a clean `main` with [Knope](https://knope.tech/installation/)
installed:

```sh
GITHUB_TOKEN="$(gh auth token)" knope release
```

The `release` workflow ignores releases the bot did not create, so this does not
publish twice.

#### One-Time Setup

1. Install [Knope Bot](https://github.com/marketplace/knope-bot) on this
   repository.
2. Create a `hex` environment (Settings → Environments), limited to `main` and
   `v*` tags.
3. On [hex.pm](https://hex.pm/), create an API key that can publish only
   `amber`, and add it to that environment as the secret `HEXPM_API_KEY`.
4. In Settings → General, allow only squash merging, with "Pull request title
   and description" as the commit message.
