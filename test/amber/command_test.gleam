import amber
import amber/build/os
import amber/child_process
import amber/command
import amber/command/command_option
import amber/command/command_output.{CommandOutput}
import amber/env
import amber/error
import amber/fs_file
import amber/make_temp
import amber/open
import amber/remove
import amber/signal
import amber/stdio_option
import gleam/bit_array
import gleam/bool
import gleam/dict
import gleam/int
import gleam/javascript/promise
import gleam/option.{None, Some}
import gleam/string
import gleeunit/should
import gossamer
import gossamer/abort_signal
import gossamer/json
import gossamer/stream/readable_stream
import gossamer/stream/readable_stream/reader
import gossamer/stream/writable_stream
import gossamer/stream/writable_stream/writer

pub fn command_with_cwd_is_async_test() {
  let assert Ok(cwd) =
    amber.make_temp_dir_sync_with([make_temp.Prefix("deno_command_test")])

  let exit_code_file_lock = "deno_was_here.lock"
  let exit_code_file = "deno_was_here"
  let program_file = "poll_exit.ts"
  let program = "
const file = await Deno.open(\"" <> exit_code_file_lock <> "\", { write: true, create: true });
async function tryExit() {
  await file.lock(true);
  try {
    const code = parseInt(await Deno.readTextFile(\"" <> exit_code_file <> "\"));
    Deno.exit(code);
  } catch {
    // Retry if we got here before deno wrote the file.
    setTimeout(tryExit, 0.01);
  } finally {
    await file.unlock();
  }
}

tryExit();
"

  let assert Ok(_) =
    amber.write_file_sync(
      cwd <> "/" <> program_file,
      bit_array.from_string(program),
    )

  let assert Ok(exec_path) = amber.exec_path()

  let command =
    command.new_with(exec_path, [
      command_option.Cwd(cwd),
      command_option.Args(["run", "-RW", program_file]),
      command_option.Stdout(stdio_option.Inherit),
      command_option.Stderr(stdio_option.Inherit),
    ])

  let assert Ok(child) = command.spawn(command)
  let code = 84

  let assert Ok(file) =
    amber.open_sync_with(cwd <> "/" <> exit_code_file_lock, [
      open.Write,
      open.Create,
    ])

  let assert Ok(_) = file |> fs_file.lock_sync(True)

  let assert Ok(_) =
    amber.write_file_sync(
      cwd <> "/" <> exit_code_file,
      bit_array.from_string(int.to_string(code)),
    )

  let assert Ok(_) = file |> fs_file.unlock_sync()

  use result <- promise.map(child |> child_process.status())
  let assert Ok(status) = result

  let assert Ok(_) = amber.remove_sync_with(cwd, [remove.Recursive])

  should.equal(status.code, code)
  should.equal(status.success, False)
  should.equal(status.signal, None)
}

pub fn command_stdin_piped_test() {
  let assert Ok(exec_path) = amber.exec_path()

  let command =
    command.new_with(exec_path, [
      command_option.Args([
        "eval",
        "
const buffer = new Uint8Array(5);
await Deno.stdin.read(buffer);
if (new TextDecoder().decode(buffer) !== \"hello\") {
  throw new Error('Expected \\'hello\\'')
}
",
      ]),
      command_option.Stdin(stdio_option.Piped),
      command_option.Stdout(stdio_option.Null),
      command_option.Stderr(stdio_option.Null),
    ])

  let assert Ok(child) = command |> command.spawn()

  child
  |> child_process.stdout()
  |> should.equal(
    Error(error.Other("Cannot get 'stdout': 'stdout' is not piped")),
  )

  child
  |> child_process.stderr()
  |> should.equal(
    Error(error.Other("Cannot get 'stderr': 'stderr' is not piped")),
  )

  let msg = <<"hello":utf8>>
  let assert Ok(stdin) = child |> child_process.stdin()
  let writer = stdin |> writable_stream.get_writer() |> ok
  use _ <- promise.await(writer |> writer.write(msg))
  writer.release_lock(writer)

  use _ <- promise.await(stdin |> writable_stream.close())
  use result <- promise.map(child |> child_process.status())
  let assert Ok(status) = result
  should.equal(status.success, True)
  should.equal(status.code, 0)
  should.equal(status.signal, None)
}

pub fn command_stdin_piped_error_test() {
  let assert Ok(exec_path) = amber.exec_path()

  let command =
    command.new_with(exec_path, [
      command_option.Args(["info"]),
      command_option.Stdout(stdio_option.Null),
      command_option.Stderr(stdio_option.Null),
    ])

  let assert Ok(child) = command |> command.spawn()

  should.equal(
    child |> child_process.stdin(),
    Error(error.Other("Cannot get 'stdin': 'stdin' is not piped")),
  )

  should.equal(
    child |> child_process.stdout(),
    Error(error.Other("Cannot get 'stdout': 'stdout' is not piped")),
  )

  should.equal(
    child |> child_process.stderr(),
    Error(error.Other("Cannot get 'stderr': 'stderr' is not piped")),
  )

  use _result <- promise.await(child |> child_process.status())
  promise.resolve(Nil)
}

pub fn command_stdout_piped_test() {
  let assert Ok(exec_path) = amber.exec_path()

  let command =
    command.new_with(exec_path, [
      command_option.Args([
        "eval", "await Deno.stdout.write(new TextEncoder().encode('hello'))",
      ]),
      command_option.Stderr(stdio_option.Null),
      command_option.Stdout(stdio_option.Piped),
    ])

  let assert Ok(child) = command |> command.spawn()

  should.equal(
    child |> child_process.stdin(),
    Error(error.Other("Cannot get 'stdin': 'stdin' is not piped")),
  )

  should.equal(
    child |> child_process.stderr(),
    Error(error.Other("Cannot get 'stderr': 'stderr' is not piped")),
  )

  let assert Ok(stdout) = child |> child_process.stdout()
  let reader = stdout |> readable_stream.get_reader() |> ok
  use res <- promise.await(reader |> reader.read())
  should.equal(res, Ok(Some(<<"hello":utf8>>)))

  use res_end <- promise.await(reader |> reader.read())
  should.equal(res_end, Ok(None))
  reader.release_lock(reader)

  use result <- promise.map(child |> child_process.status())
  let assert Ok(status) = result
  should.equal(status.success, True)
  should.equal(status.code, 0)
  should.equal(status.signal, None)
}

pub fn command_stderr_piped_test() {
  let assert Ok(exec_path) = amber.exec_path()

  let command =
    command.new_with(exec_path, [
      command_option.Args([
        "eval", "await Deno.stderr.write(new TextEncoder().encode('hello'))",
      ]),
      command_option.Stdout(stdio_option.Null),
      command_option.Stderr(stdio_option.Piped),
    ])

  let assert Ok(child) = command |> command.spawn()

  should.equal(
    child |> child_process.stdin(),
    Error(error.Other("Cannot get 'stdin': 'stdin' is not piped")),
  )

  should.equal(
    child |> child_process.stdout(),
    Error(error.Other("Cannot get 'stdout': 'stdout' is not piped")),
  )

  let assert Ok(stderr) = child |> child_process.stderr()
  let reader = stderr |> readable_stream.get_reader() |> ok
  use res <- promise.await(reader |> reader.read())
  should.equal(res, Ok(Some(<<"hello":utf8>>)))

  use res_end <- promise.await(reader |> reader.read())
  should.equal(res_end, Ok(None))
  reader.release_lock(reader)

  use result <- promise.map(child |> child_process.status())
  let assert Ok(status) = result
  should.equal(status.success, True)
  should.equal(status.code, 0)
  should.equal(status.signal, None)
}

pub fn command_redirect_stdout_stderr_test() {
  let assert Ok(exec_path) = amber.exec_path()
  let assert Ok(temp_dir) = amber.make_temp_dir_sync()
  let file_name = temp_dir <> "/redirected_stdio.txt"
  let assert Ok(file) =
    amber.open_sync_with(file_name, [open.Create, open.Write])

  let command =
    command.new_with(exec_path, [
      command_option.Args([
        "eval",
        "Deno.stderr.write(new TextEncoder().encode('error\\n')); Deno.stdout.write(new TextEncoder().encode('output\\n'));",
      ]),
      command_option.Stdout(stdio_option.Piped),
      command_option.Stderr(stdio_option.Piped),
    ])

  let assert Ok(child) = command |> command.spawn()

  let assert Ok(stdout) = child |> child_process.stdout()
  use _ <- promise.await(
    stdout
    |> readable_stream.pipe_to(
      file |> fs_file.writable(),
      with: prevent_close(),
    ),
  )
  let assert Ok(stderr) = child |> child_process.stderr()
  use _ <- promise.await(
    stderr
    |> readable_stream.pipe_to(
      file |> fs_file.writable(),
      with: readable_stream.pipe_options(),
    ),
  )
  use _result <- promise.map(child |> child_process.status())

  let assert Ok(file_contents) = amber.read_file_sync(file_name)
  let text = ok(bit_array.to_string(file_contents))

  should.be_true(text |> string.contains("error"))
  should.be_true(text |> string.contains("output"))
}

pub fn command_redirect_stdin_test() {
  let assert Ok(exec_path) = amber.exec_path()
  let assert Ok(temp_dir) = amber.make_temp_dir_sync()
  let file_name = temp_dir <> "/redirected_stdio.txt"
  let assert Ok(_) = amber.write_text_file_sync(file_name, "hello")
  let assert Ok(file) = amber.open_sync_with(file_name, [open.Read])

  let command =
    command.new_with(exec_path, [
      command_option.Args([
        "eval",
        "
        const buffer = new Uint8Array(5);
        await Deno.stdin.read(buffer);
        if (new TextDecoder().decode(buffer) !== \"hello\") {
          throw new Error('Expected \\'hello\\'')
        }
        ",
      ]),
      command_option.Stdin(stdio_option.Piped),
      command_option.Stdout(stdio_option.Null),
      command_option.Stderr(stdio_option.Null),
    ])

  let assert Ok(child) = command |> command.spawn()

  let assert Ok(stdin) = child |> child_process.stdin()
  use _ <- promise.await(
    file
    |> fs_file.readable()
    |> readable_stream.pipe_to(stdin, with: prevent_close()),
  )

  use _ <- promise.await(stdin |> writable_stream.close())
  use result <- promise.map(child |> child_process.status())
  let assert Ok(status) = result
  should.equal(status.code, 0)
}

pub fn command_kill_success_test() {
  let assert Ok(exec_path) = amber.exec_path()

  let command =
    command.new_with(exec_path, [
      command_option.Args(["eval", "setTimeout(() => {}, 10000)"]),
      command_option.Stdout(stdio_option.Null),
      command_option.Stderr(stdio_option.Null),
    ])

  let assert Ok(child) = command |> command.spawn()

  let _ = child |> child_process.kill_with(signal.SIGKILL)
  use result <- promise.map(child |> child_process.status())
  let assert Ok(status) = result

  should.equal(status.success, False)
  case amber.build().os {
    os.Windows -> {
      should.equal(status.code, 1)
      should.equal(status.signal, None)
    }
    _ -> {
      should.equal(status.code, 137)
      should.equal(status.signal, Some(signal.SIGKILL))
    }
  }
}

pub fn child_process_explicit_resource_management_test() {
  let assert Ok(exec_path) = amber.exec_path()

  let dead_promise = {
    let command =
      command.new_with(exec_path, [
        command_option.Args(["eval", "setTimeout(() => {}, 10000)"]),
        command_option.Stdout(stdio_option.Null),
        command_option.Stderr(stdio_option.Null),
      ])
    let assert Ok(spawned) = command |> command.spawn()
    use child <- child_process.using(spawned)
    use result <- promise.map(child |> child_process.status())
    let assert Ok(status) = result
    status.signal
  }

  use dead <- promise.map(dead_promise)

  case amber.build().os {
    os.Windows -> {
      should.equal(dead, None)
    }
    _ -> {
      should.equal(dead, Some(signal.SIGTERM))
    }
  }
}

pub fn child_process_explicit_resource_management_manual_close_test() {
  let assert Ok(exec_path) = amber.exec_path()

  let command =
    command.new_with(exec_path, [
      command_option.Args(["eval", "setTimeout(() => {}, 10000)"]),
      command_option.Stdout(stdio_option.Null),
      command_option.Stderr(stdio_option.Null),
    ])
  let assert Ok(spawned) = command |> command.spawn()
  use child <- child_process.using(spawned)
  let _ = child |> child_process.kill_with(signal.SIGTERM)
  use _result <- promise.await(child |> child_process.status())
  promise.resolve(Nil)
}

pub fn command_kill_optional_test() {
  let assert Ok(exec_path) = amber.exec_path()

  let command =
    command.new_with(exec_path, [
      command_option.Args(["eval", "setTimeout(() => {}, 10000)"]),
      command_option.Stdout(stdio_option.Null),
      command_option.Stderr(stdio_option.Null),
    ])
  let assert Ok(child) = command |> command.spawn()

  let _ = child |> child_process.kill()
  use result <- promise.map(child |> child_process.status())
  let assert Ok(status) = result

  should.equal(status.success, False)
  case amber.build().os {
    os.Windows -> {
      should.equal(status.code, 1)
      should.equal(status.signal, None)
    }
    _ -> {
      should.equal(status.code, 143)
      should.equal(status.signal, Some(signal.SIGTERM))
    }
  }
}

pub fn command_abort_test() {
  let assert Ok(exec_path) = amber.exec_path()
  let #(signal, abort) = abort_signal.new()
  let command =
    command.new_with(exec_path, [
      command_option.Args(["eval", "setTimeout(console.log, 1e8)"]),
      command_option.Signal(signal),
      command_option.Stdout(stdio_option.Null),
      command_option.Stderr(stdio_option.Null),
    ])
  let assert Ok(child) = command |> command.spawn()
  gossamer.queue_microtask(fn() { abort(abort_signal.Default) })
  use result <- promise.map(child |> child_process.status())
  let assert Ok(status) = result
  should.equal(status.success, False)
  case amber.build().os {
    os.Windows -> {
      should.equal(status.code, 1)
      should.equal(status.signal, None)
    }
    _ -> {
      should.equal(status.success, False)
      should.equal(status.code, 143)
    }
  }
}

pub fn command_sync_success_test() {
  let assert Ok(exec_path) = amber.exec_path()

  let assert Ok(output) =
    command.new_with(exec_path, [
      command_option.Args(["eval", "console.log('hello world')"]),
    ])
    |> command.output_sync()

  // TODO(@han-tyumi): Copy-paste `CommandStatus` into `CommandOutput`?
  should.equal(output.success, True)
  should.equal(output.code, 0)
  should.equal(output.signal, None)
}

pub fn command_sync_not_found_test() {
  command.new_with("this file hopefully doesn't exist", [])
  |> command.output_sync()
  |> should.equal(Error(error.NotFound))
}

// TODO(@han-tyumi): Errors (e.g., NotFound) are missing additional info.
pub fn cwd_not_found_test() {
  let assert Ok(exec_path) = amber.exec_path()
  let assert Ok(cwd) = amber.cwd()

  command.new_with(exec_path, [
    command_option.Cwd(cwd <> "/non-existent-directory"),
  ])
  |> command.output_sync()
  |> should.equal(Error(error.NotFound))
}

// TODO(@han-tyumi): Non-sync version's error is NotFound.
pub fn cwd_not_directory_test() {
  let assert Ok(exec_path) = amber.exec_path()

  command.new_with(exec_path, [command_option.Cwd(exec_path)])
  |> command.output_sync()
  |> should.be_error()
}

pub fn command_sync_failed_with_code_test() {
  let assert Ok(exec_path) = amber.exec_path()

  let assert Ok(output) =
    command.new_with(exec_path, [
      command_option.Args(["eval", "Deno.exit(41 + 1)"]),
    ])
    |> command.output_sync()
  should.equal(output.success, False)
  should.equal(output.code, 42)
  should.equal(output.signal, None)
}

pub fn command_sync_failed_with_signal_test() {
  let assert Ok(exec_path) = amber.exec_path()

  let assert Ok(output) =
    command.new_with(exec_path, [
      command_option.Args(["eval", "Deno.kill(Deno.pid, 'SIGKILL')"]),
    ])
    |> command.output_sync()
  should.equal(output.success, False)
  case amber.build().os {
    os.Windows -> {
      should.equal(output.code, 1)
      should.equal(output.signal, None)
    }
    _ -> {
      should.equal(output.code, 128 + 9)
      should.equal(output.signal, Some(signal.SIGKILL))
    }
  }
}

pub fn command_sync_output_test() {
  let assert Ok(exec_path) = amber.exec_path()

  let assert Ok(CommandOutput(stdout:, ..)) =
    command.new_with(exec_path, [
      command_option.Args([
        "eval", "await Deno.stdout.write(new TextEncoder().encode('hello'))",
      ]),
    ])
    |> command.output_sync()

  let s = ok(bit_array.to_string(stdout))
  should.equal(s, "hello")
}

pub fn command_sync_stderr_output_test() {
  let assert Ok(exec_path) = amber.exec_path()

  let assert Ok(CommandOutput(stderr:, ..)) =
    command.new_with(exec_path, [
      command_option.Args([
        "eval", "await Deno.stderr.write(new TextEncoder().encode('error'))",
      ]),
    ])
    |> command.output_sync()

  let s = ok(bit_array.to_string(stderr))
  should.equal(s, "error")
}

pub fn command_sync_env_test() {
  let assert Ok(exec_path) = amber.exec_path()

  let assert Ok(CommandOutput(stdout:, ..)) =
    command.new_with(exec_path, [
      command_option.Args([
        "eval",
        "Deno.stdout.write(new TextEncoder().encode(Deno.env.get('FOO') + Deno.env.get('BAR')))",
      ]),
      command_option.Env(dict.from_list([#("FOO", "0123"), #("BAR", "4567")])),
    ])
    |> command.output_sync()

  let s = ok(bit_array.to_string(stdout))
  should.equal(s, "01234567")
}

pub fn command_sync_clear_env_test() {
  let assert Ok(exec_path) = amber.exec_path()
  let assert Ok(Nil) = env.set("AMBER_PARENT_ONLY", "1")

  let assert Ok(CommandOutput(stdout:, ..)) =
    command.new_with(exec_path, [
      command_option.Args(["eval", "-p", "JSON.stringify(Deno.env.toObject())"]),
      command_option.ClearEnv,
      command_option.Env(dict.from_list([#("FOO", "23147")])),
    ])
    |> command.output_sync()

  let assert Ok(json.Object(obj)) =
    ok(bit_array.to_string(stdout))
    |> json.parse()
  let assert Ok(Nil) = env.delete("AMBER_PARENT_ONLY")

  // Object equality can't be checked, as the OS and Deno may add variables of
  // their own to a child process.
  should.equal(obj |> dict.get("FOO"), Ok(json.String("23147")))
  should.be_false(obj |> dict.has_key("AMBER_PARENT_ONLY"))
}

pub fn command_sync_uid_test() {
  use <- bool.guard(when: amber.build().os == os.Windows, return: Nil)

  let assert Ok(CommandOutput(stdout:, ..)) =
    command.new_with("id", [command_option.Args(["-u"])])
    |> command.output_sync()

  let current_uid = ok(bit_array.to_string(stdout))

  use <- bool.guard(when: current_uid == "0", return: Nil)

  command.new_with("echo", [
    command_option.Args(["fhqwhgads"]),
    command_option.Uid(0),
  ])
  |> command.output_sync()
  |> should.equal(Error(error.PermissionDenied))
}

pub fn command_sync_gid_test() {
  use <- bool.guard(when: amber.build().os == os.Windows, return: Nil)

  let assert Ok(CommandOutput(stdout:, ..)) =
    command.new_with("id", [command_option.Args(["-g"])])
    |> command.output_sync()

  let current_gid = ok(bit_array.to_string(stdout))

  use <- bool.guard(when: current_gid == "0", return: Nil)

  command.new_with("echo", [
    command_option.Args(["fhqwhgads"]),
    command_option.Gid(0),
  ])
  |> command.output_sync()
  |> should.equal(Error(error.PermissionDenied))
}

pub fn spawn_sync_stdin_piped_fails_test() {
  command.new_with("id", [command_option.Stdin(stdio_option.Piped)])
  |> command.output_sync()
  |> should.equal(
    Error(error.Other(
      "Piped stdin is not supported for this function, use 'Deno.Command.spawn()' instead",
    )),
  )
}

pub fn command_kill_after_status_test() {
  let assert Ok(exec_path) = amber.exec_path()

  let command =
    command.new_with(exec_path, [
      command_option.Args(["help"]),
      command_option.Stdout(stdio_option.Null),
      command_option.Stderr(stdio_option.Null),
    ])
  let assert Ok(child) = command |> command.spawn()
  use _result <- promise.map(child |> child_process.status())
  child
  |> child_process.kill()
  |> should.equal(Error(error.Other("Child process has already terminated")))
}

// TODO(@han-tyumi): Should have error message: "Failed to spawn 'doesntexist'"
pub fn process_name_in_spawn_error_test() {
  command.new_with("doesntexist", [])
  |> command.output_sync()
  |> should.equal(Error(error.NotFound))
}

pub fn command_with_cwd_or_path_test() {
  let assert Ok(exec_path) = amber.exec_path()
  let assert Ok(cwd) =
    amber.make_temp_dir_sync_with([make_temp.Prefix("deno_command_test")])
  let suffix = case amber.build().os {
    os.Windows -> ".exe"
    _ -> ""
  }

  let assert Ok(_) = amber.mkdir_sync(cwd <> "/subdir")
  let assert Ok(_) =
    amber.copy_file_sync(exec_path, cwd <> "/subdir/my_binary" <> suffix)

  // cwd
  let output =
    command.new_with("./my_binary" <> suffix, [
      command_option.Cwd(cwd <> "/subdir"),
      command_option.Args(["-v"]),
    ])
    |> command.output_sync()
  case output {
    Ok(output) -> should.equal(output.success, True)
    Error(_) -> Nil
  }

  // path
  let output =
    command.new_with("my_binary" <> suffix, [
      command_option.Env(dict.from_list([#("PATH", cwd <> "/subdir")])),
      command_option.Args(["-v"]),
    ])
    |> command.output_sync()
  case output {
    Ok(output) -> should.equal(output.success, True)
    Error(_) -> Nil
  }

  let assert Ok(_) = amber.remove_sync_with(cwd, [remove.Recursive])
}

pub fn output_when_manually_consuming_streams_test() {
  let assert Ok(exec_path) = amber.exec_path()

  let command =
    command.new_with(exec_path, [
      command_option.Args(["eval", "console.log('hello world')"]),
      command_option.Stdout(stdio_option.Piped),
      command_option.Stderr(stdio_option.Piped),
    ])

  let assert Ok(child) = command |> command.spawn()

  // consume stdout
  let assert Ok(stdout) = child |> child_process.stdout()
  use stdout_text <- promise.await(readable_stream.read_text(stdout))
  should.equal(
    stdout_text,
    Ok(
      "hello world
",
    ),
  )

  // consume stderr
  let assert Ok(stderr) = child |> child_process.stderr()
  use stderr_text <- promise.await(readable_stream.read_text(stderr))
  should.equal(stderr_text, Ok(""))

  use result <- promise.map(child |> child_process.output())
  let assert Ok(output) = result
  should.equal(output.success, True)
  should.equal(output.code, 0)
  should.equal(output.signal, None)
  should.equal(output.stdout, <<>>)
  should.equal(output.stderr, <<>>)
}

fn ok(result) {
  let assert Ok(value) = result
  value
}

fn prevent_close() {
  readable_stream.pipe_options() |> readable_stream.set_prevent_close(True)
}
