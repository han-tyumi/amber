# FFI Architecture

How a Gleam signature reaches a Deno API, and how the build wires the two
together.

## Files in a binding

| File                         | Holds                                            |
| ---------------------------- | ------------------------------------------------ |
| `src/amber/<module>.gleam`   | Public types and `@external` signatures.         |
| `src/amber/<module>.ffi.ts`  | The TypeScript that calls Deno.                  |
| `src/amber/<module>.type.ts` | Type aliases backing external types.             |
| `src/amber/<type>.ts`        | Converters between Gleam values and Deno values. |

The top-level `Deno.*` functions live in `src/amber.gleam` and
`src/amber.ffi.ts`.

## The FFI pattern

The Gleam side declares the signature and points at the built `.ffi.mjs` file:

```gleam
@external(javascript, "./amber.ffi.mjs", "link_sync")
pub fn link_sync(from oldpath: String, to newpath: String) -> Result(Nil, Error)
```

The TypeScript side takes its type from the generated Gleam module, so
`just check` fails when the two disagree:

```ts
import type * as $deno from "$/amber/amber.mjs";
import { fromThrows } from "~/amber/error.ts";

export const link_sync: typeof $deno.link_sync = (oldpath, newpath) => {
  return fromThrows(() => Deno.linkSync(oldpath, newpath));
};
```

For a call that returns a promise, use `fromPromise`. It only sees rejections.
The call itself runs before `fromPromise` does, so a synchronous throw escapes
it. Where the API can throw synchronously, make the call inside an `async`
function so the throw becomes a rejection. `Command.output` is one: it throws
when `stdin` is piped.

```ts
return fromPromise((async () => await command.output())());
```

[Throw detection](./throw-detection.md) says which calls need a `Result`.

## External types

A JavaScript object that Gleam only passes around is an external type:

```gleam
@external(javascript, "./command.type.ts", "Command$")
pub type Command
```

```ts
export type Command$ = Deno.Command;
```

## Converters

A Gleam custom type reaches TypeScript as an opaque class. Read it with the
generated predicates and accessors, such as `$open.OpenOption$isAppend` and
`$open.OpenOption$Mode$0`, never through its fields. A converter used by more
than one FFI file is a plain `.ts` file beside the Gleam module, such as
`src/amber/signal.ts`, which converts `Signal` in both directions.

Shared helpers for Gleam's standard types are in `src/utils/`:

- [`bit_array.ts`](../../src/utils/bit_array.ts): `Uint8Array` to `BitArray` and
  back.
- [`dict.ts`](../../src/utils/dict.ts): `Dict` to plain object and back.
- [`list.ts`](../../src/utils/list.ts): array to `List` and back.
- [`option.ts`](../../src/utils/option.ts): nullable value to `Option`.
- [`result.ts`](../../src/utils/result.ts): nullable value or throwing call to
  `Result`.
- [`stream.ts`](../../src/utils/stream.ts): stream of `Uint8Array` to stream of
  `BitArray`, and readable streams back.
- [`time.ts`](../../src/utils/time.ts): `Date` to `Timestamp` and back, and
  `Duration` to seconds.

## Build

`just build` runs three steps:

1. `deno task build` runs `build.ts`, which bundles every `src/**/*.ffi.ts` into
   a `.ffi.mjs` beside it. The `.ffi.mjs` files are generated and ignored by
   git.
2. `gleam build` compiles the Gleam into `build/`.
3. `patch/` is copied over `build/`. It replaces each package's generated
   `gleam.d.mts`, which TypeScript otherwise rejects for duplicate exports.

A new dependency whose modules the FFI imports needs its own
`patch/dev/javascript/<package>/gleam.d.mts`, with the same one line as the
others.

`just check` and `just test` need a build first: `just check` reads `build/`
through `$/` imports, and `just test` loads the `.ffi.mjs` bundles the build
writes.

## Import aliases

| Alias | Resolves to             | Use it for                               |
| ----- | ----------------------- | ---------------------------------------- |
| `$/`  | `build/dev/javascript/` | Generated Gleam modules and the prelude. |
| `~/`  | `src/`                  | Hand-written TypeScript.                 |

Generated amber modules are at `$/amber/amber/<module>.mjs`, and the top-level
one is at `$/amber/amber.mjs`. A `.type.ts` file is loaded from the built
package as it is, without bundling, so it uses neither alias.
