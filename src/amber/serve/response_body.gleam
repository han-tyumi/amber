//// The body of a response sent by a server from
//// [`amber/serve`](../serve.html).

import gleam/fetch.{type FetchBody}
import gossamer/stream/readable_stream.{type ReadableStream}

/// The body of a response to send.
///
/// A response with a status of `204`, `205` or `304` can't have a body, so its
/// body is ignored.
///
pub type ResponseBody {
  /// Text, encoded as UTF-8. The `content-type` is `text/plain;charset=UTF-8`
  /// unless the response has a `content-type` header.
  ///
  Text(String)
  /// Bytes, sent as they are. A partial last byte is padded with zero bits.
  ///
  Bytes(BitArray)
  /// Bytes, sent as the stream produces them. Building the response fails if
  /// the stream is already locked.
  ///
  Stream(ReadableStream(BitArray))
  /// The body of another response or request, such as one from
  /// [`fetch.send`](https://hexdocs.pm/gleam_fetch/gleam/fetch.html#send).
  /// Building the response fails if the body has already been read.
  ///
  /// `fetch.send` decompresses a body sent as `gzip` or `br` but leaves its
  /// headers as they were. The `content-encoding` and `content-length` copied
  /// from such a response are dropped.
  ///
  Fetched(FetchBody)
}
