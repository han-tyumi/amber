import amber/error.{type Error}
import gleam/javascript/promise.{type Promise}
import gossamer/stream/writable_stream.{type WritableStream}

/// Write the bytes in `p` to `stderr`.
///
/// Resolves to the number of bytes written.
///
/// **It is not guaranteed that all the bytes will be written in a single
/// call.** A partial last byte is padded with zero bits.
///
/// ## Examples
///
/// ```gleam
/// let data = <<"Hello world":utf8>>
/// use result <- promise.map(stderr.write(data))
/// let assert Ok(bytes_written) = result
/// // bytes_written == 11
/// ```
///
@external(javascript, "./stderr.ffi.mjs", "write")
pub fn write(p: BitArray) -> Promise(Result(Int, Error))

/// Synchronously write the bytes in `p` to `stderr`.
///
/// Returns the number of bytes written.
///
/// **It is not guaranteed that all the bytes will be written in a single
/// call.** A partial last byte is padded with zero bits.
///
/// ## Examples
///
/// ```gleam
/// let data = <<"Hello world":utf8>>
/// let assert Ok(bytes_written) = stderr.write_sync(data)
/// // bytes_written == 11
/// ```
///
@external(javascript, "./stderr.ffi.mjs", "write_sync")
pub fn write_sync(p: BitArray) -> Result(Int, Error)

/// Closes `stderr`, freeing the resource.
///
/// ## Examples
///
/// ```gleam
/// let assert Ok(_) = stderr.close()
/// ```
///
@external(javascript, "./stderr.ffi.mjs", "close")
pub fn close() -> Result(Nil, Error)

/// A writable stream interface to `stderr`.
///
@external(javascript, "./stderr.ffi.mjs", "writable")
pub fn writable() -> WritableStream(BitArray)

/// Checks if `stderr` is a TTY (terminal).
///
/// ## Examples
///
/// ```gleam
/// // This example is system and context specific
/// stderr.is_terminal() // True
/// ```
///
@external(javascript, "./stderr.ffi.mjs", "is_terminal")
pub fn is_terminal() -> Bool
