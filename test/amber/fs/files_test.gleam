import amber
import amber/bytes_read
import amber/error
import amber/fs_file
import amber/open
import amber/remove
import amber/seek_mode
import amber/write_file
import gleam/bit_array
import gleam/int
import gleam/javascript/promise
import gleam/option.{Some}
import gleam/time/timestamp
import gleeunit/should
import gossamer/array_buffer
import gossamer/stream/readable_stream
import gossamer/stream/readable_stream/default_controller
import gossamer/uint8_array

pub fn open_sync_mode_test() {
  let assert Ok(temp_dir) = amber.make_temp_dir_sync()
  let path = temp_dir <> "/test_open_sync.txt"

  use _file <- fs_file.using(
    amber.open_sync_with(path, [open.Write, open.CreateNew, open.Mode(0o626)]),
  )

  // Non-windows systems only.
  let assert Ok(stat) = amber.stat_sync(path)
  let assert Some(mode) = stat.mode
  should.equal(int.bitwise_and(mode, 0o777), {
    let assert Ok(mask) = amber.umask()
    int.bitwise_and(0o626, mask |> int.bitwise_not)
  })

  Ok(Nil)
}

pub fn open_options_test() {
  let filename = "test/testdata/assets/fixture.json"

  should.equal(
    amber.open_sync_with(filename, [open.Truncate]),
    Error(error.Other("'truncate' option requires 'write' to be true")),
  )

  should.equal(
    amber.open_sync_with(filename, [open.Create]),
    Error(error.Other(
      "'create' or 'createNew' options require 'write' or 'append' to be true",
    )),
  )

  should.equal(
    amber.open_sync_with(filename, [open.CreateNew]),
    Error(error.Other(
      "'create' or 'createNew' options require 'write' or 'append' to be true",
    )),
  )
}

pub fn open_sync_not_found_test() {
  should.equal(
    amber.open_sync_with("bad_file_name", [open.Read]),
    Error(error.NotFound),
  )
}

pub fn create_sync_file_test() {
  let assert Ok(temp_dir) = amber.make_temp_dir_sync()
  let filename = temp_dir <> "/test.txt"

  let assert Ok(f) = amber.create_sync(filename)

  let assert Ok(file_info) = amber.stat_sync(filename)
  should.be_true(file_info.is_file)
  should.equal(file_info.size, 0)

  let data = <<"hello":utf8>>
  let assert Ok(_) = f |> fs_file.write_sync(data)

  let assert Ok(file_info) = amber.stat_sync(filename)
  should.equal(file_info.size, 5)

  let assert Ok(_) = fs_file.close(f)
  let assert Ok(_) = amber.remove_sync_with(temp_dir, [remove.Recursive])
}

pub fn open_mode_write_test() {
  let assert Ok(temp_dir) = amber.make_temp_dir_sync()
  let filename = temp_dir <> "hello.txt"
  let data = <<"hello world!\n":utf8>>
  let assert Ok(file) =
    amber.open_sync_with(filename, [open.Create, open.Write, open.Truncate])

  // Assert file was created.
  let assert Ok(file_info) = amber.stat_sync(filename)
  should.be_true(file_info.is_file)
  should.equal(file_info.size, 0)

  // Write some data.
  let assert Ok(_) = file |> fs_file.write_sync(data)
  let assert Ok(file_info) = amber.stat_sync(filename)
  should.equal(file_info.size, 13)

  // Assert we can't read from file.
  let buf = uint8_array.from_buffer(array_buffer.new(20))
  should.be_error(file |> fs_file.read_sync(buf))
  let assert Ok(_) = fs_file.close(file)

  // Assert that existing file is truncated on open.
  let assert Ok(file) =
    amber.open_sync_with(filename, [open.Write, open.Truncate])
  let assert Ok(_) = fs_file.close(file)
  let assert Ok(stat) = amber.stat_sync(filename)
  should.equal(stat.size, 0)
  let assert Ok(_) = amber.remove_sync_with(temp_dir, [remove.Recursive])
}

pub fn open_mode_write_read_test() {
  let assert Ok(temp_dir) = amber.make_temp_dir_sync()
  let filename = temp_dir <> "hello.txt"
  let data = <<"hello world!\n":utf8>>

  use file <- fs_file.using(
    amber.open_sync_with(filename, [
      open.Write,
      open.Truncate,
      open.Create,
      open.Read,
    ]),
  )

  // Assert file was created.
  let assert Ok(file_info) = amber.stat_sync(filename)
  should.be_true(file_info.is_file)
  should.equal(file_info.size, 0)

  // Write some data.
  let assert Ok(_) = file |> fs_file.write_sync(data)
  let assert Ok(file_info) = amber.stat_sync(filename)
  should.equal(file_info.size, 13)
  let buf = uint8_array.from_buffer(array_buffer.new(20))

  // Seeking from beginning of a file.
  let seek_position = 0
  let assert Ok(cursor_position) =
    file |> fs_file.seek_sync(seek_position, seek_mode.Start)
  should.equal(seek_position, cursor_position)
  let result = file |> fs_file.read_sync(buf)
  // TODO(@han-tyumi): Move bytes_read into amber/deno/read?
  should.equal(result, Ok(bytes_read.Bytes(13)))
  let assert Ok(_) = amber.remove_sync_with(temp_dir, [remove.Recursive])
  Ok(Nil)
}

pub fn seek_sync_start_test() {
  let filename = "test/testdata/assets/hello.txt"
  use file <- fs_file.using(amber.open_sync(filename))

  // Deliberately move 1 step forward ("H").
  let assert Ok(_) =
    file |> fs_file.read_sync(uint8_array.from_buffer(array_buffer.new(1)))

  // Skipping "Hello".
  // Seeking from beginning of a file plus seek_position.
  let seek_position = 6
  let assert Ok(cursor_position) =
    file |> fs_file.seek_sync(seek_position, seek_mode.Start)
  should.equal(seek_position, cursor_position)
  let buf = uint8_array.from_buffer(array_buffer.new(6))
  let assert Ok(_) = file |> fs_file.read_sync(buf)
  let decoded = ok(bit_array.to_string(uint8_array.to_bit_array(buf)))
  should.equal(decoded, "world!")
  Ok(Nil)
}

pub fn seek_sync_current_test() {
  let filename = "test/testdata/assets/hello.txt"
  use file <- fs_file.using(amber.open_sync(filename))

  // Deliberately move 1 step forward ("H").
  let assert Ok(_) =
    file |> fs_file.read_sync(uint8_array.from_buffer(array_buffer.new(1)))

  // Skipping "ello".
  let seek_position = 5
  // Seek position is relative to current cursor position after read.
  let assert Ok(cursor_position) =
    file |> fs_file.seek_sync(seek_position, seek_mode.Current)
  should.equal(seek_position + 1, cursor_position)
  let buf = uint8_array.from_buffer(array_buffer.new(6))
  let assert Ok(_) = file |> fs_file.read_sync(buf)
  let decoded = ok(bit_array.to_string(uint8_array.to_bit_array(buf)))
  should.equal(decoded, "world!")
  Ok(Nil)
}

pub fn seek_sync_end_test() {
  let filename = "test/testdata/assets/hello.txt"
  use file <- fs_file.using(amber.open_sync(filename))

  // Deliberately move 1 step forward ("H").
  let assert Ok(_) =
    file |> fs_file.read_sync(uint8_array.from_buffer(array_buffer.new(1)))

  let seek_position = -6
  // Seek from end of file that has 12 chars, 12 - 6 = 6.
  let assert Ok(cursor_position) =
    file |> fs_file.seek_sync(seek_position, seek_mode.End)
  should.equal(6, cursor_position)
  let buf = uint8_array.from_buffer(array_buffer.new(6))
  let assert Ok(_) = file |> fs_file.read_sync(buf)
  let decoded = ok(bit_array.to_string(uint8_array.to_bit_array(buf)))
  should.equal(decoded, "world!")
  Ok(Nil)
}

pub fn file_truncate_to_length_sync_success_test() {
  let assert Ok(temp_dir) = amber.make_temp_dir_sync()
  let filename = temp_dir <> "/test_file_truncate_sync.txt"
  use file <- fs_file.using(
    amber.open_sync_with(filename, [open.Create, open.Read, open.Write]),
  )

  let assert Ok(_) = file |> fs_file.truncate_to_length_sync(20)
  let assert Ok(data) = amber.read_file_sync(filename)
  should.equal(bit_array.byte_size(data), 20)
  let assert Ok(_) = file |> fs_file.truncate_to_length_sync(5)
  let assert Ok(data) = amber.read_file_sync(filename)
  should.equal(bit_array.byte_size(data), 5)
  let assert Ok(_) = file |> fs_file.truncate_to_length_sync(-5)
  let assert Ok(data) = amber.read_file_sync(filename)
  should.equal(bit_array.byte_size(data), 0)

  let assert Ok(_) = amber.remove_sync(filename)
  Ok(Nil)
}

pub fn file_stat_sync_success_test() {
  use file <- fs_file.using(amber.open_sync("README.md"))
  let assert Ok(file_info) = file |> fs_file.stat_sync()
  should.be_true(file_info.is_file)
  should.be_false(file_info.is_symlink)
  should.be_false(file_info.is_directory)
  should.be_true(file_info.size > 0)
  should.be_some(file_info.atime)
  should.be_some(file_info.mtime)
  // The `birthtime` field is not available on linux before kernel version 4.11.
  should.be_some(file_info.birthtime)
  Ok(Nil)
}

pub fn readable_stream_test() {
  let assert Ok(file) = amber.open_sync("test/testdata/assets/hello.txt")
  use result <- promise.map(
    file |> fs_file.readable |> readable_stream.read_bytes,
  )
  should.equal(result, Ok(<<"Hello world!":utf8>>))
}

pub fn writable_stream_test() {
  let assert Ok(path) = amber.make_temp_file_sync()
  let assert Ok(file) = amber.open_sync_with(path, [open.Write])
  let #(source, controller) = readable_stream.controlled()
  let assert Ok(_) = default_controller.enqueue(controller, <<"hello ":utf8>>)
  let assert Ok(_) = default_controller.enqueue(controller, <<"world!":utf8>>)
  let assert Ok(_) = default_controller.close(controller)

  use result <- promise.map(
    source
    |> readable_stream.pipe_to(
      fs_file.writable(file),
      with: readable_stream.pipe_options(),
    ),
  )
  should.equal(result, Ok(Nil))
  should.equal(amber.read_text_file_sync(path), Ok("hello world!"))
}

pub fn write_sliced_bit_array_test() {
  let assert Ok(path) = amber.make_temp_file_sync()
  let assert <<_:size(4), sliced:bits>> = <<0x01, 0x23, 0x45>>
  let assert <<byte_aligned:bytes-size(2), rest:bits>> = sliced

  let assert Ok(_) = amber.write_file_sync(path, byte_aligned)
  should.equal(amber.read_file_sync(path), Ok(<<0x12, 0x34>>))

  let assert Ok(_) = amber.write_file_sync(path, rest)
  should.equal(amber.read_file_sync(path), Ok(<<0x50>>))
}

pub fn write_file_sync_with_test() {
  let assert Ok(path) = amber.make_temp_file_sync()
  let assert Ok(_) = amber.write_file_sync(path, <<1, 2>>)
  let assert Ok(_) =
    amber.write_file_sync_with(path, <<3>>, [write_file.Append])
  should.equal(amber.read_file_sync(path), Ok(<<1, 2, 3>>))
}

pub fn utime_sync_test() {
  let assert Ok(path) = amber.make_temp_file_sync()
  let accessed = timestamp.from_unix_seconds_and_nanoseconds(1_700_000_000, 0)
  let modified =
    timestamp.from_unix_seconds_and_nanoseconds(1_600_000_000, 123_456_789)

  let assert Ok(_) = amber.utime_sync(path, atime: accessed, mtime: modified)
  let assert Ok(file_info) = amber.stat_sync(path)
  should.equal(file_info.atime, Some(accessed))
  should.equal(
    file_info.mtime,
    Some(timestamp.from_unix_seconds_and_nanoseconds(1_600_000_000, 123_000_000)),
  )
}

pub fn utime_sync_before_epoch_test() {
  let assert Ok(path) = amber.make_temp_file_sync()
  let time = timestamp.from_unix_seconds(-86_400)

  let assert Ok(_) = amber.utime_sync(path, atime: time, mtime: time)
  let assert Ok(file_info) = amber.stat_sync(path)
  should.equal(file_info.mtime, Some(time))
}

pub fn utime_sync_out_of_range_test() {
  let assert Ok(path) = amber.make_temp_file_sync()
  let time = timestamp.from_unix_seconds(100_000_000 * 86_400 + 1)
  let assert Error(error.Other(_)) =
    amber.utime_sync(path, atime: time, mtime: time)
}

pub fn fs_file_utime_sync_test() {
  let assert Ok(path) = amber.make_temp_file_sync()
  use file <- fs_file.using(amber.open_sync_with(path, [open.Write]))
  let time = timestamp.from_unix_seconds(1_000_000_000)

  let assert Ok(_) = fs_file.utime_sync(file, atime: time, mtime: time)
  let assert Ok(file_info) = fs_file.stat_sync(file)
  should.equal(file_info.mtime, Some(time))
  Ok(Nil)
}

pub fn read_text_file_non_utf8_test() {
  let assert Ok(path) = amber.make_temp_file_sync()
  use file <- fs_file.using(amber.open_sync_with(path, [open.Write]))
  let assert Ok(_) =
    file
    |> fs_file.write_sync(<<"hello ":utf8>>)
  let assert Ok(_) = file |> fs_file.write_sync(<<0xC0>>)

  let assert Ok(res_sync) = amber.read_text_file_sync(path)
  should.equal(res_sync, "hello \u{fffd}")
  Ok(Nil)
}

pub fn fs_file_explicit_resource_management_test() {
  let assert Ok(file) =
    fs_file.using(
      amber.open_sync_with("test/testdata/assets/hello.txt", [open.Read]),
      fn(file) {
        let assert Ok(stat) = fs_file.stat_sync(file)
        should.be_true(stat.is_file)
        Ok(file)
      },
    )
  should.equal(fs_file.stat_sync(file), Error(error.BadResource))
}

pub fn fs_file_explicit_resource_management_manual_close_test() {
  use file <- fs_file.using(
    amber.open_sync_with("test/testdata/assets/hello.txt", [open.Read]),
  )
  let assert Ok(_) = fs_file.close(file)
  should.equal(fs_file.stat_sync(file), Error(error.BadResource))
  Ok(Nil)
}

pub fn fs_file_datasync_sync_success_test() {
  let assert Ok(temp_dir) = amber.make_temp_dir_sync()
  let filename = temp_dir <> "/test_fdatasync_sync.txt"
  let assert Ok(file) =
    amber.open_sync_with(filename, [open.Read, open.Write, open.Create])
  let data = <<0:size(512)>>
  let assert Ok(_) = file |> fs_file.write_sync(data)
  let assert Ok(_) = file |> fs_file.sync_data_sync()
  let assert Ok(contents) = amber.read_file_sync(filename)
  should.equal(contents, data)
  let assert Ok(_) = file |> fs_file.close
  let assert Ok(_) = amber.remove_sync(filename)
}

pub fn fs_file_sync_sync_success_test() {
  let assert Ok(temp_dir) = amber.make_temp_dir_sync()
  let filename = temp_dir <> "/test_fsync_sync.txt"
  let assert Ok(file) =
    amber.open_sync_with(filename, [open.Read, open.Write, open.Create])
  let size = 64
  let assert Ok(_) = file |> fs_file.truncate_to_length_sync(size)
  let assert Ok(_) = file |> fs_file.sync_sync()
  let assert Ok(stat) = file |> fs_file.stat_sync
  should.equal(stat.size, size)
  let assert Ok(_) = file |> fs_file.close
  let assert Ok(_) = amber.remove_sync(filename)
}

pub fn fs_file_is_terminal_test() {
  use file <- fs_file.using(
    amber.open_sync_with("test/testdata/assets/hello.txt", [open.Read]),
  )
  should.be_false(file |> fs_file.is_terminal)
  Ok(Nil)
}

// TODO(@han-tyumi): See about adding `fsFileLockFileAsync` test.

fn ok(result) {
  let assert Ok(value) = result
  value
}
