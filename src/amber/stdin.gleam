import amber/error.{type Error}
import amber/set_raw.{type SetRawOption}
import gleam/javascript/promise.{type Promise}
import gleam/option.{type Option}
import gossamer/stream/readable_stream.{type ReadableStream}
import gossamer/uint8_array.{type Uint8Array}

/// Read the incoming data from `stdin` into an array buffer (`p`).
///
/// Resolves to either the number of bytes read during the operation or EOF
/// (`None`) if there was nothing more to read.
///
/// It is possible for a read to successfully return with `0` bytes. This
/// does not indicate EOF.
///
/// **It is not guaranteed that the full buffer will be read in a single
/// call.**
///
/// ## Examples
///
/// ```gleam
/// // If the text "hello world" is piped into the script:
/// let buf = uint8_array.from_buffer(array_buffer.new(100))
/// use result <- promise.map(stdin.read(buf))
/// let assert Ok(bytes_read) = result
/// // bytes_read == Some(11)
/// let assert Ok(data) =
///   uint8_array.to_bit_array(buf) |> bit_array.slice(at: 0, take: 11)
/// // data == <<"hello world":utf8>>
/// ```
///
@external(javascript, "./stdin.ffi.mjs", "read")
pub fn read(p: Uint8Array) -> Promise(Result(Option(Int), Error))

/// Synchronously read from the incoming data from `stdin` into an array
/// buffer (`p`).
///
/// Returns either the number of bytes read during the operation or EOF
/// (`None`) if there was nothing more to read.
///
/// It is possible for a read to successfully return with `0` bytes. This
/// does not indicate EOF.
///
/// **It is not guaranteed that the full buffer will be read in a single
/// call.**
///
/// ## Examples
///
/// ```gleam
/// // If the text "hello world" is piped into the script:
/// let buf = uint8_array.from_buffer(array_buffer.new(100))
/// let assert Ok(bytes_read) = stdin.read_sync(buf)
/// // bytes_read == Some(11)
/// let assert Ok(data) =
///   uint8_array.to_bit_array(buf) |> bit_array.slice(at: 0, take: 11)
/// // data == <<"hello world":utf8>>
/// ```
///
@external(javascript, "./stdin.ffi.mjs", "read_sync")
pub fn read_sync(p: Uint8Array) -> Result(Option(Int), Error)

/// Closes `stdin`, freeing the resource.
///
/// ## Examples
///
/// ```gleam
/// let assert Ok(_) = stdin.close()
/// ```
///
@external(javascript, "./stdin.ffi.mjs", "close")
pub fn close() -> Result(Nil, Error)

/// A readable stream interface to `stdin`.
///
@external(javascript, "./stdin.ffi.mjs", "readable")
pub fn readable() -> ReadableStream(BitArray)

/// Set TTY to be under raw mode or not. In raw mode, characters are read and
/// returned as is, without being processed. All special processing of
/// characters by the terminal is disabled, including echoing input
/// characters. Reading from a TTY device in raw mode is faster than reading
/// from a TTY device in canonical mode.
///
/// ## Examples
///
/// ```gleam
/// let assert Ok(_) = stdin.set_raw(True)
/// ```
///
@external(javascript, "./stdin.ffi.mjs", "set_raw")
pub fn set_raw(mode: Bool) -> Result(Nil, Error)

/// Set TTY to be under raw mode or not with options.
///
/// ## Examples
///
/// ```gleam
/// let assert Ok(_) = stdin.set_raw_with(True, [set_raw.Cbreak(True)])
/// ```
///
@external(javascript, "./stdin.ffi.mjs", "set_raw_with")
pub fn set_raw_with(
  mode mode: Bool,
  with options: List(SetRawOption),
) -> Result(Nil, Error)

/// Checks if `stdin` is a TTY (terminal).
///
/// ## Examples
///
/// ```gleam
/// // This example is system and context specific
/// stdin.is_terminal() // True
/// ```
///
@external(javascript, "./stdin.ffi.mjs", "is_terminal")
pub fn is_terminal() -> Bool
