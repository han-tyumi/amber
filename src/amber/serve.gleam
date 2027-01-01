import amber/error.{type Error}
import amber/net_addr.{type NetAddr}
import amber/response_body.{type ResponseBody}
import amber/serve/serve_handler_info.{type ServeHandlerInfo}
import amber/serve/serve_option.{type ServeOption}
import gleam/dynamic.{type Dynamic}
import gleam/fetch.{type FetchBody, type FetchError}
import gleam/http/request.{type Request}
import gleam/http/response.{type Response, Response}
import gleam/javascript/promise.{type Promise}
import gleam/result
import gossamer/stream/readable_stream.{type ReadableStream}

@external(javascript, "./serve.type.ts", "HttpServer$")
pub type HttpServer

/// A promise that resolves once server finishes - eg. when aborted using
/// the signal passed to `ServeOption.Signal`.
///
@external(javascript, "./serve.ffi.mjs", "finished")
pub fn finished(of server: HttpServer) -> Promise(Result(Nil, Error))

/// The local address this server is listening on.
///
@external(javascript, "./serve.ffi.mjs", "addr")
pub fn addr(of server: HttpServer) -> NetAddr

/// Make the server block the event loop from finishing.
///
@external(javascript, "./serve.ffi.mjs", "ref")
pub fn ref(server: HttpServer) -> Nil

/// Make the server not block the event loop from finishing.
///
@external(javascript, "./serve.ffi.mjs", "unref")
pub fn unref(server: HttpServer) -> Nil

/// Gracefully close the server. No more new connections are accepted,
/// while pending requests are allowed to finish.
///
@external(javascript, "./serve.ffi.mjs", "shutdown")
pub fn shutdown(server: HttpServer) -> Promise(Result(Nil, Error))

/// Serves HTTP requests with the given handler.
///
/// Read the body of a request with [`read_text_body`](#read_text_body),
/// [`read_bytes_body`](#read_bytes_body) or
/// [`read_json_body`](#read_json_body), or as it arrives with
/// [`stream_body`](#stream_body). The host of a request is `localhost` when its
/// `Host` header is malformed.
///
/// ## Examples
///
/// ```gleam
/// serve.serve(fn(_request, _info) {
///   response.new(200)
///   |> response.set_body(response_body.Text("Hello, world!"))
///   |> promise.resolve
/// })
/// ```
///
@external(javascript, "./serve.ffi.mjs", "serve")
pub fn serve(
  handler: fn(Request(FetchBody), ServeHandlerInfo) ->
    Promise(Response(ResponseBody)),
) -> Result(HttpServer, Error)

/// Serves HTTP requests with the given options and handler.
///
/// ## Examples
///
/// ```gleam
/// let assert Ok(server) =
///   serve.serve_with(
///     [serve_option.Port(3000), serve_option.Hostname("127.0.0.1")],
///     fn(_request, _info) {
///       response.new(200)
///       |> response.set_body(response_body.Text("Hello, world!"))
///       |> promise.resolve
///     },
///   )
/// ```
///
@external(javascript, "./serve.ffi.mjs", "serve_with")
pub fn serve_with(
  with options: List(ServeOption),
  apply handler: fn(Request(FetchBody), ServeHandlerInfo) ->
    Promise(Response(ResponseBody)),
) -> Result(HttpServer, Error)

/// Reads the body of a request as text, replacing invalid UTF-8 with U+FFFD.
///
/// Returns `Error(UnableToReadBody)` if the body has already been read, or if
/// the connection fails first.
///
/// ## Examples
///
/// ```gleam
/// serve.serve(fn(request, _info) {
///   use result <- promise.map(serve.read_text_body(request))
///   case result {
///     Ok(request) ->
///       response.new(200)
///       |> response.set_body(response_body.Text(request.body))
///     Error(_) ->
///       response.new(400)
///       |> response.set_body(response_body.Text("Unreadable body"))
///   }
/// })
/// ```
///
pub fn read_text_body(
  request: Request(FetchBody),
) -> Promise(Result(Request(String), FetchError)) {
  read_body(request, fetch.read_text_body)
}

/// Reads the body of a request as bytes.
///
/// Returns `Error(UnableToReadBody)` if the body has already been read, or if
/// the connection fails first.
///
pub fn read_bytes_body(
  request: Request(FetchBody),
) -> Promise(Result(Request(BitArray), FetchError)) {
  read_body(request, fetch.read_bytes_body)
}

/// Reads the body of a request as JSON. Decode the result with
/// [`gleam/dynamic/decode`](https://hexdocs.pm/gleam_stdlib/gleam/dynamic/decode.html).
///
/// Returns `Error(InvalidJsonBody)` if the body is not valid JSON, has already
/// been read, or if the connection fails first.
///
pub fn read_json_body(
  request: Request(FetchBody),
) -> Promise(Result(Request(Dynamic), FetchError)) {
  read_body(request, fetch.read_json_body)
}

/// Streams the body of a request as it arrives, without holding all of it in
/// memory. The stream is empty if the request has no body, and fails if the
/// connection does.
///
/// Returns `Error(UnableToReadBody)` if the body has already been read, or is
/// being read.
///
/// ## Examples
///
/// ```gleam
/// serve.serve(fn(request, _info) {
///   let assert Ok(upload) = serve.stream_body(request)
///   let assert Ok(file) = amber.create_sync("upload.bin")
///   use result <- promise.map(readable_stream.pipe_to(
///     upload,
///     fs_file.writable(file),
///     with: readable_stream.pipe_options(),
///   ))
///   let status = case result {
///     Ok(_) -> 201
///     Error(_) -> 500
///   }
///   response.new(status) |> response.set_body(response_body.Text(""))
/// })
/// ```
///
@external(javascript, "./serve.ffi.mjs", "stream_body")
pub fn stream_body(
  request: Request(FetchBody),
) -> Result(ReadableStream(BitArray), FetchError)

fn read_body(
  request: Request(FetchBody),
  read: fn(Response(FetchBody)) -> Promise(Result(Response(body), FetchError)),
) -> Promise(Result(Request(body), FetchError)) {
  use result <- promise.map(
    read(Response(status: 200, headers: [], body: request.body)),
  )
  use response <- result.map(result)
  request.set_body(request, response.body)
}
