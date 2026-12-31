# Throw Detection

Nothing that can throw or reject reaches the caller unhandled. Most calls return
a `Result`, converted at the FFI boundary;
[Choosing the signature](#choosing-the-signature) gives the three exceptions.
There are no unsafe variants. A missed throw crashes the caller's program
through a signature that promised it could not fail.

## Why it is hard

Deno's type declarations do not say everything a call can throw. A function that
looks like a plain getter may need a permission, touch a closed resource or ask
the operating system for something it refuses. Assume a call can throw until you
have shown otherwise.

## Checklist

For each API, answer all of these:

1. **Permissions.** Read its entry in `deno doc --filter Deno.<name>`. A
   permission tag, such as `allow-read`, means the call can throw `NotCapable`.
   Note every error the entry says it throws.
2. **Operating system.** Can the path be missing, the address be taken, the
   process be gone, the platform lack the feature?
3. **Resource state.** Can the file, connection or stream be closed or busy?
4. **Input.** Can a value of the Gleam parameter type be rejected, such as an
   out-of-range `Int` or a malformed `String`?
5. **Allocation.** Can a size ask for more memory than the engine gives?

Then try it, because reading is not enough:

```sh
deno eval 'Deno.chmodSync("./missing", 0o644)'
```

`deno eval` grants every permission. To see what a denial throws, run the code
without them:

```sh
echo 'Deno.hostname()' | deno run --no-prompt -
```

## Choosing the signature

Take the first that applies:

1. **Prevent it with a type.** A closed set of strings becomes a custom type, so
   an invalid value cannot be written. See `RecordType` in
   `src/amber/record_type.gleam`.
2. **Clamp a quantity.** A count or size that is zero or negative may be clamped
   to the empty case. Never clamp content, such as a path or a payload.
3. **Panic, and document it.** Only for running out of engine capacity.
4. **Return a `Result`.** Everything else.

A rejecting promise gives `Promise(Result(value, Error))`.

## Do not over-wrap

A `Result` that can never be `Error` costs every caller a branch that never
runs. If the checklist and a trial both show that a call cannot fail, return the
value. `build` and `exit_code` in `src/amber.gleam` do.

## The error type

Amber has one `Error` type, in `src/amber/error.gleam`, with a variant for each
`Deno.errors` class and `Other(String)` for the rest. Use it for every binding
rather than adding one per module. `fromThrows` and `fromPromise` in
`src/amber/error.ts` do the conversion.

An absent value that is not a failure is different: see "Absent values" in
[API mapping](./api-mapping.md).

## Test every throw condition

Each way a call can fail gets a test that asserts the variant:

```gleam
pub fn link_sync_not_found_test() {
  let assert Ok(test_dir) = amber.make_temp_dir_sync()
  let old_name = test_dir <> "/oldname"
  let new_name = test_dir <> "/newname"

  amber.link_sync(old_name, new_name)
  |> should.equal(Error(error.NotFound))
}
```

See `test/amber/fs/link_sync_test.gleam` and `test/amber/env_test.gleam`. The
test run has every permission in `gleam.toml`, so `NotCapable` cannot be tested
there.

## Never invent a cause

The doc comment names only the causes you saw in Deno's reference or produced
yourself. "Returns an error if the path does not exist" is a claim; check it.
