# API Mapping

How each kind of Deno member becomes Gleam.

## Gleam types first

Where the Gleam ecosystem already has a type for a domain, such as `Dict`,
`Option` or `BitArray`, use it rather than a new type that copies JavaScript.
Keep a lower-level JavaScript type where it adds something the Gleam one cannot:
a `Uint8Array` buffer that a read fills is one.

| Domain                  | Type                                                    |
| ----------------------- | ------------------------------------------------------- |
| Bytes                   | `BitArray`, except for a buffer that a read fills.      |
| Promise                 | `Promise` from `gleam_javascript`.                      |
| Request and response    | `Request` and `Response` from `gleam_http`.             |
| Received body           | `FetchBody` from `gleam_fetch`.                         |
| Point in time, duration | `Timestamp` and `Duration` from `gleam_time`.           |
| Other web types         | gossamer's, such as `ReadableStream` and `AbortSignal`. |

A stream of bytes is a `ReadableStream(BitArray)` or `WritableStream(BitArray)`.

## Names

Use the Deno name in `snake_case`. There is one name per operation and no
aliases.

| Deno                    | Amber                 |
| ----------------------- | --------------------- |
| `Deno.readTextFileSync` | `read_text_file_sync` |
| `Deno.linkSync`         | `link_sync`           |
| `Deno.env.get`          | `env.get`             |
| `Deno.FsFile.statSync`  | `fs_file.stat_sync`   |

- Keep Deno's `Sync` suffix as `_sync`, so the async form can take the bare
  name.
- A boolean reads as a question, such as `is_terminal`.
- A name that is reserved in JavaScript gets a trailing `_` in the FFI export
  only: `env.delete` is exported as `delete_` and `command.new` as `new_`.
- A name that is reserved in Gleam, such as `type`, takes the `_` in the Gleam
  function too.
- The generated type of a JavaScript reserved name ends in `$`, so its FFI
  annotation is `typeof $env.delete$`.

## Members

| Deno member        | Gleam function                                       |
| ------------------ | ---------------------------------------------------- |
| Constructor        | `new(..)`, such as `command.new`.                    |
| Property (read)    | Function of the object, such as `child_process.pid`. |
| Property (write)   | `set_<name>(object, value)`, returning `Nil`.        |
| Method             | Function with the object as the first argument.      |
| Top-level function | Function in `src/amber.gleam`.                       |

Deno's objects, such as files and processes, are live resources that cannot be
copied. A function that changes one returns `Nil`, or the operation's own
result, not the object: returning it would read as a new value.

## Parameters

- A required parameter is a function argument. See [Labels](./labels.md).
- Optional parameters are set through a builder. See
  [Builder patterns](./builder-patterns.md).
- A closed set of strings is a custom type, such as `RecordType`.
- An open set of strings stays a `String`. A returned value whose known cases a
  caller would match on may be a custom type with `Other(String)`, as `Os` in
  `src/amber/build/os.gleam` is.
- A callback is a function argument. One called for its side effects returns any
  type, `fn(x) -> a`, so the caller does not have to end it with `Nil`.

## Absent values

| Case                                   | Gleam                          |
| -------------------------------------- | ------------------------------ |
| Return may be absent, call cannot fail | `Result(a, Nil)`               |
| Return may be absent, call can fail    | `Result(a, Error)`, `NotFound` |
| Record field may be absent             | `Option(a)`                    |

`global_this.prompt` is the first case and `env.get` the second.

## Errors

A call that can throw or reject returns a `Result`, with the exceptions in
[Throw detection](./throw-detection.md).
