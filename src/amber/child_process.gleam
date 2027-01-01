import amber/command/command_output.{type CommandOutput}
import amber/command/command_status.{type CommandStatus}
import amber/error.{type Error}
import amber/signal.{type Signal}
import gleam/javascript/promise.{type Promise}
import gossamer/stream/readable_stream.{type ReadableStream}
import gossamer/stream/writable_stream.{type WritableStream}

@external(javascript, "./child_process.type.ts", "ChildProcess$")
pub type ChildProcess

@external(javascript, "./child_process.ffi.mjs", "stdin")
pub fn stdin(
  of process: ChildProcess,
) -> Result(WritableStream(BitArray), Error)

@external(javascript, "./child_process.ffi.mjs", "stdout")
pub fn stdout(
  of process: ChildProcess,
) -> Result(ReadableStream(BitArray), Error)

@external(javascript, "./child_process.ffi.mjs", "stderr")
pub fn stderr(
  of process: ChildProcess,
) -> Result(ReadableStream(BitArray), Error)

@external(javascript, "./child_process.ffi.mjs", "pid")
pub fn pid(of process: ChildProcess) -> Int

@external(javascript, "./child_process.ffi.mjs", "status")
pub fn status(of process: ChildProcess) -> Promise(Result(CommandStatus, Error))

@external(javascript, "./child_process.ffi.mjs", "output")
pub fn output(of process: ChildProcess) -> Promise(Result(CommandOutput, Error))

@external(javascript, "./child_process.ffi.mjs", "kill")
pub fn kill(process: ChildProcess) -> Result(Nil, Error)

@external(javascript, "./child_process.ffi.mjs", "kill_with")
pub fn kill_with(
  process: ChildProcess,
  with signal: Signal,
) -> Result(Nil, Error)

@external(javascript, "./child_process.ffi.mjs", "ref")
pub fn ref(process: ChildProcess) -> ChildProcess

@external(javascript, "./child_process.ffi.mjs", "unref")
pub fn unref(process: ChildProcess) -> ChildProcess

@external(javascript, "./child_process.ffi.mjs", "using_")
pub fn using(
  process: ChildProcess,
  apply fun: fn(ChildProcess) -> Promise(a),
) -> Promise(a)
