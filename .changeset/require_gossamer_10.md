---
default: major
---

# Require gossamer 10 and use its standard Gleam types

gossamer 9 and earlier are no longer supported. Signatures now use types from
`gleam_fetch`, `gleam_http`, `gleam_javascript` and `gleam_time`, so add the
ones you import to your `gleam.toml`. Gleam 1.15 or newer is required.

Async functions return `Promise` from `gleam/javascript/promise` instead of
`gossamer/promise`. Use `promise.map` when the callback returns a plain value,
and `promise.await` when it returns another promise.
