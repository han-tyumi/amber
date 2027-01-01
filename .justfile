set dotenv-load := true

bootstrap:
  lefthook install
  deno install
  gleam deps download
  just build

clean:
  gleam clean
  -deno task clean

build:
  deno task build
  gleam build
  cp -r patch/* build/

test:
  #!/usr/bin/env bash
  set -eo pipefail

  # A test whose promise never settles ends the run early with exit code 0, so
  # require the success summary, which is worded differently across gleeunit
  # versions.
  gleam test \
    | awk '/[1-9][0-9]* (tests, 0 failures|passed, no failures)/ { passed = 1 } { print; fflush() } END { exit !passed }' \
    || { echo "Tests failed, or the run ended before every test finished." >&2; exit 1; }

check:
  deno check --all 'src/**/*.ts' 'scripts/**/*.ts' build.ts
  deno lint

format:
  deno fmt -q
  gleam format

docs:
  gleam docs build

# Measures the minimum Deno version, updating runtime.toml and the README badge.
floors: build
  deno run -A scripts/deno_floor.ts

# Everything CI and a release require to pass.
gate: clean build check test docs
  deno run -A scripts/deno_floor.ts --check

watch +recipes:
  watchexec --no-meta -c -e gleam,mjs,ts,md,json -- just {{recipes}}

publish *args:
  gleam publish {{args}}
