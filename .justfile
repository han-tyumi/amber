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
  gleam test

check:
  deno check --all 'src/**/*.ts' 'scripts/**/*.ts'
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
