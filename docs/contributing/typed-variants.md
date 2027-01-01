# Typed Variants

A typed variant is a second function for one Deno API, fixed to one kind of
input or output.

## When to add one

Add one only if at least one of these holds:

- it takes an input type the others cannot,
- it is a common operation that gets a better type this way, or
- the difference has a name a caller would look for.

Otherwise write one function and make every parameter required. A variant has to
add capability: a second name for the same call is an alias.

`resolve_dns_mx` and its siblings are the good case. `Deno.resolveDns` returns a
different shape per record type, so each shape has a function that says so:

```gleam
amber.resolve_dns(domain, record_type: record_type.A)
// Promise(Result(List(String), Error))

amber.resolve_dns_mx(domain)
// Promise(Result(List(MxRecord), Error))
```

## Naming

- `new()` makes the empty or default value and `new(x)` the usual one.
- `from_<type>` converts from another type.
- Otherwise the suffix names what differs, concretely: `_mx`, `_to_length`.
- No `_with` or `_with_<name>`. Optional settings go through a
  [builder](./builder-patterns.md).

The one case for `_with`: the bare function returns `Nil` because it cannot
fail, and the extended one returns a `Result` because its input can be rejected.

`kill_with`, `open_sync_with` and the other `_with` functions in the current API
do not follow this. See [Existing code](../../CONTRIBUTING.md#existing-code).

## Collections

Take and return `List` for a collection, not one variant per collection type.
