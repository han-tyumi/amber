---
default: major
---

# Use `Timestamp` and `Duration` for times

- `mtime`, `atime` and `birthtime` in `FileInfo` are `Option(Timestamp)` instead
  of `Option(Date)`.
- `amber.utime_sync` and `fs_file.utime_sync` take a `Timestamp` instead of a
  number of seconds. Wrap existing values in `timestamp.from_unix_seconds`.
- `amber.os_uptime` returns a `Duration` instead of a number of seconds.
- `upgrade_web_socket_option.IdleTimeout` takes a `Duration` instead of a number
  of seconds. Wrap existing values in `duration.seconds`.
