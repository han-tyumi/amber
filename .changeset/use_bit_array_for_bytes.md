---
default: major
---

# Use `BitArray` for bytes

These now take or return a `BitArray` instead of a `Uint8Array`:

- `amber.read_file_sync`, `amber.write_file_sync` and
  `amber.write_file_sync_with`
- `fs_file.write_sync`, `conn.write`, and `write` and `write_sync` in `stdout`
  and `stderr`
- the `stdout` and `stderr` fields of `CommandOutput`
- the chunks of every `readable` and `writable` stream, and of the `stdin`,
  `stdout` and `stderr` streams of a `ChildProcess`

Stream types now come from `gossamer/stream/readable_stream` and
`gossamer/stream/writable_stream`. The `read` and `read_sync` functions still
fill a `Uint8Array`.
