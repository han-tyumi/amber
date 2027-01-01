import amber
import amber/conn
import amber/conn/tcp_conn
import amber/net_addr.{type NetAddr}
import amber/response_body
import amber/serve
import amber/serve/serve_option
import gleam/bit_array
import gleam/dynamic/decode
import gleam/fetch.{UnableToReadBody}
import gleam/http
import gleam/http/request
import gleam/http/response
import gleam/int
import gleam/javascript/promise.{type Promise}
import gleam/list
import gleam/option.{None, Some}
import gleam/string
import gleeunit/should
import gossamer/abort_signal
import gossamer/fetch_extra
import gossamer/stream/readable_stream
import gossamer/stream/readable_stream/default_controller
import gossamer/stream/readable_stream/reader

const serve_port = 4511

pub fn http_server_basic_test() {
  let #(signal, abort) = abort_signal.new()
  let #(listening, resolve_listening) = promise.start()

  let assert Ok(server) =
    serve.serve_with(
      [
        serve_option.Port(serve_port),
        serve_option.Signal(signal),
        serve_option.OnListen(resolve_listening),
      ],
      fn(request, info) {
        should.equal(info.remote_addr.hostname, "127.0.0.1")

        use result <- promise.map(serve.read_text_body(request))
        let assert Ok(request) = result
        should.equal(request.body, "")

        response.new(200)
        |> response.set_header("foo", "bar")
        |> response.set_body(response_body.Text("Hello World"))
      },
    )

  use addr <- promise.await(listening)
  let server_addr = serve.addr(server)
  should.equal(addr.hostname, server_addr.hostname)
  should.equal(addr.port, server_addr.port)

  let assert Ok(request) = request.to(url_of(addr, "/"))
  use result <- promise.await(send(request))
  let assert Ok(response) = result
  let assert Ok(clone) = fetch_extra.response_clone(response)

  use result <- promise.await(fetch.read_text_body(response))
  let assert Ok(response) = result
  should.equal(response.body, "Hello World")
  should.equal(response.get_header(response, "foo"), Ok("bar"))

  use result <- promise.await(fetch.read_text_body(clone))
  let assert Ok(clone) = result
  should.equal(clone.body, "Hello World")

  abort(abort_signal.Default)
  use result <- promise.map(serve.finished(server))
  should.equal(result, Ok(Nil))
}

pub fn request_parts_test() {
  let #(received, resolve_received) = promise.start()
  use addr <- with_server([], fn(request, _info) {
    resolve_received(request.set_body(request, Nil))
    promise.resolve(text_response(200, ""))
  })

  let assert Ok(request) = request.to(url_of(addr, "/a%20b/c?d=e&f=%26"))
  use _ <- promise.await(
    request
    |> request.set_method(http.Delete)
    |> request.set_header("x-custom", "value")
    |> send,
  )

  use request <- promise.map(received)
  should.equal(request.method, http.Delete)
  should.equal(request.scheme, http.Http)
  should.equal(request.host, "127.0.0.1")
  should.equal(request.port, Some(addr.port))
  should.equal(request.path, "/a%20b/c")
  should.equal(request.query, Some("d=e&f=%26"))
  should.equal(request.get_query(request), Ok([#("d", "e"), #("f", "&")]))
  should.equal(request.get_header(request, "x-custom"), Ok("value"))
}

pub fn request_without_query_test() {
  let #(received, resolve_received) = promise.start()
  use addr <- with_server([], fn(request, _info) {
    resolve_received(request.query)
    promise.resolve(text_response(200, ""))
  })

  use _ <- promise.await(get(addr))
  use query <- promise.map(received)
  should.equal(query, None)
}

pub fn read_text_body_test() {
  use addr <- with_server([], fn(request, _info) {
    use result <- promise.map(serve.read_text_body(request))
    let assert Ok(request) = result
    text_response(200, string.uppercase(request.body))
  })

  use body <- promise.map(post(addr, <<"héllo":utf8>>))
  should.equal(body, #(200, <<"HÉLLO":utf8>>))
}

pub fn read_bytes_body_test() {
  use addr <- with_server([], fn(request, _info) {
    use result <- promise.map(serve.read_bytes_body(request))
    let assert Ok(request) = result
    response.new(200)
    |> response.set_body(response_body.Bytes(<<request.body:bits, 0, 255>>))
  })

  use body <- promise.map(post(addr, <<1, 254>>))
  should.equal(body, #(200, <<1, 254, 0, 255>>))
}

pub fn read_json_body_test() {
  use addr <- with_server([], fn(request, _info) {
    use result <- promise.map(serve.read_json_body(request))
    case result {
      Ok(request) -> {
        let assert Ok(name) =
          decode.run(request.body, decode.at(["name"], decode.string))
        text_response(200, name)
      }
      Error(_) -> text_response(400, "")
    }
  })

  use valid <- promise.await(post(addr, <<"{\"name\":\"Lucy\"}":utf8>>))
  should.equal(valid, #(200, <<"Lucy":utf8>>))

  use invalid <- promise.map(post(addr, <<"{":utf8>>))
  should.equal(invalid, #(400, <<>>))
}

pub fn read_body_twice_test() {
  use addr <- with_server([], fn(request, _info) {
    use _ <- promise.await(serve.read_text_body(request))
    use result <- promise.map(serve.read_text_body(request))
    should.equal(result, Error(UnableToReadBody))
    text_response(200, "")
  })

  use #(status, _) <- promise.map(post(addr, <<"body":utf8>>))
  should.equal(status, 200)
}

pub fn read_interrupted_body_test() {
  let #(results, resolve_results) = promise.start()
  use addr <- with_server([], fn(request, _info) {
    use result <- promise.map(serve.read_text_body(request))
    resolve_results(result)
    text_response(200, "")
  })

  use result <- promise.await(amber.connect(addr.port))
  let assert Ok(tcp) = result
  let client = tcp_conn.to_conn(tcp)
  use _ <- promise.await(
    conn.write(client, <<
      "POST / HTTP/1.1\r\nHost: localhost\r\nContent-Length: 10\r\n\r\nabc":utf8,
    >>),
  )
  let assert Ok(_) = conn.close(client)
  use result <- promise.map(results)
  should.equal(result, Error(UnableToReadBody))
}

pub fn stream_body_test() {
  let #(chunks, resolve_chunks) = promise.start()
  use addr <- with_server([], fn(request, _info) {
    let assert Ok(stream) = serve.stream_body(request)
    let assert Ok(stream_reader) = readable_stream.get_reader(stream)
    use first <- promise.await(reader.read(stream_reader))
    resolve_chunks(first)
    should.equal(serve.stream_body(request), Error(UnableToReadBody))
    use second <- promise.await(reader.read(stream_reader))
    use end <- promise.map(reader.read(stream_reader))
    should.equal(second, Ok(Some(<<"two":utf8>>)))
    should.equal(end, Ok(None))
    text_response(200, "")
  })

  use result <- promise.await(amber.connect(addr.port))
  let assert Ok(tcp) = result
  let client = tcp_conn.to_conn(tcp)
  use _ <- promise.await(
    conn.write(client, <<
      "POST / HTTP/1.1\r\nHost: localhost\r\nContent-Length: 6\r\n":utf8,
      "Connection: close\r\n\r\none":utf8,
    >>),
  )
  use first <- promise.await(chunks)
  should.equal(first, Ok(Some(<<"one":utf8>>)))

  use _ <- promise.await(conn.write(client, <<"two":utf8>>))
  use result <- promise.map(readable_stream.read_text(conn.readable(client)))
  let assert Ok(received) = result
  should.be_true(string.starts_with(received, "HTTP/1.1 200"))
}

pub fn stream_body_as_response_test() {
  use addr <- with_server([], fn(request, _info) {
    let assert Ok(stream) = serve.stream_body(request)
    response.new(200)
    |> response.set_body(response_body.Stream(stream))
    |> promise.resolve
  })

  use body <- promise.await(post(addr, <<"echo":utf8>>))
  should.equal(body, #(200, <<"echo":utf8>>))

  use no_body <- promise.map(get(addr))
  should.equal(no_body, #(200, <<>>))
}

pub fn stream_body_after_read_test() {
  use addr <- with_server([], fn(request, _info) {
    use _ <- promise.map(serve.read_text_body(request))
    should.equal(serve.stream_body(request), Error(UnableToReadBody))
    text_response(200, "")
  })

  use #(status, _) <- promise.map(post(addr, <<"body":utf8>>))
  should.equal(status, 200)
}

pub fn stream_response_test() {
  use addr <- with_server([], fn(_request, _info) {
    let chunks = list.map(["one ", "two ", "three"], bit_array.from_string)
    response.new(200)
    |> response.set_body(response_body.Stream(stream_of(chunks)))
    |> promise.resolve
  })

  use body <- promise.map(get(addr))
  should.equal(body, #(200, <<"one two three":utf8>>))
}

pub fn echo_request_body_test() {
  use addr <- with_server([], fn(request, _info) {
    response.new(200)
    |> response.set_body(response_body.Fetched(request.body))
    |> promise.resolve
  })

  use body <- promise.map(post(addr, <<"echo":utf8>>))
  should.equal(body, #(200, <<"echo":utf8>>))
}

pub fn proxy_response_test() {
  use upstream <- with_server([], fn(_request, _info) {
    text_response(201, "from upstream")
    |> response.set_header("x-upstream", "yes")
    |> promise.resolve
  })
  let #(headers, resolve_headers) = promise.start()
  use proxy <- with_server([], fn(_request, _info) {
    let assert Ok(request) = request.to(url_of(upstream, "/"))
    use result <- promise.map(send(request))
    let assert Ok(response) = result
    resolve_headers(response.headers)
    response.map(response, response_body.Fetched)
  })

  use body <- promise.await(get(proxy))
  should.equal(body, #(201, <<"from upstream":utf8>>))
  use headers <- promise.map(headers)
  should.equal(list.key_find(headers, "x-upstream"), Ok("yes"))
}

pub fn proxy_compressed_response_test() {
  let assert Ok(compressed) =
    bit_array.base64_decode("H4sIAAAAAAAC/8tIzcnJVyjPL8pJAQCFEUoNCwAAAA==")
  use upstream <- with_server([], fn(_request, _info) {
    response.new(200)
    |> response.set_header("content-encoding", "gzip")
    |> response.set_body(response_body.Bytes(compressed))
    |> promise.resolve
  })
  use proxy <- with_server([], fn(_request, _info) {
    let assert Ok(request) = request.to(url_of(upstream, "/"))
    use result <- promise.map(send(request))
    let assert Ok(response) = result
    should.equal(response.get_header(response, "content-encoding"), Ok("gzip"))
    response.map(response, response_body.Fetched)
  })

  use body <- promise.map(get(proxy))
  should.equal(body, #(200, <<"hello world":utf8>>))
}

pub fn null_body_status_test() {
  use addr <- with_server([], fn(_request, _info) {
    promise.resolve(text_response(204, "ignored"))
  })

  use body <- promise.map(get(addr))
  should.equal(body, #(204, <<>>))
}

pub fn repeated_response_header_test() {
  use addr <- with_server([], fn(_request, _info) {
    text_response(200, "")
    |> response.prepend_header("set-cookie", "b=2")
    |> response.prepend_header("set-cookie", "a=1")
    |> promise.resolve
  })

  let assert Ok(request) = request.to(url_of(addr, "/"))
  use result <- promise.await(send(request))
  let assert Ok(response) = result
  use _ <- promise.map(fetch.read_text_body(response))
  should.equal(list.key_filter(response.headers, "set-cookie"), ["a=1", "b=2"])
}

pub fn invalid_response_reaches_on_error_test() {
  let on_error = serve_option.OnError(fn(_error) { text_response(500, "oops") })
  use addr <- with_server([on_error], fn(request, _info) {
    case request.method {
      http.Get -> promise.resolve(text_response(999, ""))
      _ -> {
        use _ <- promise.map(serve.read_text_body(request))
        response.new(200)
        |> response.set_body(response_body.Fetched(request.body))
      }
    }
  })

  use invalid_status <- promise.await(get(addr))
  should.equal(invalid_status, #(500, <<"oops":utf8>>))

  use already_read <- promise.map(post(addr, <<"body":utf8>>))
  should.equal(already_read, #(500, <<"oops":utf8>>))
}

pub fn malformed_host_test() {
  use addr <- with_server([], fn(request, _info) {
    let query = option.unwrap(request.query, "no query")
    let text = string.join([request.host, request.path, query], " ")
    promise.resolve(text_response(200, text))
  })

  let hosts = ["a b", "a/b?c", "a?b", "a#b", "user@a", "a\\b", "/", "é/b"]
  use responses <- promise.map(
    promise.await_list(
      list.map(hosts, fn(host) {
        send_raw(
          addr,
          "GET /path?key=value HTTP/1.1\r\nHost: "
            <> host
            <> "\r\nConnection: close\r\n\r\n",
        )
      }),
    ),
  )
  list.each(responses, fn(response) {
    should.be_true(string.ends_with(response, "\nlocalhost /path key=value"))
  })
}

pub fn absolute_request_target_test() {
  use addr <- with_server([], fn(request, _info) {
    promise.resolve(text_response(200, request.host <> " " <> request.path))
  })

  use response <- promise.map(send_raw(
    addr,
    "GET http://example.com/path HTTP/1.1\r\nHost: a/b\r\nConnection: close\r\n\r\n",
  ))
  should.be_true(string.ends_with(response, "\nexample.com /path"))
}

pub fn asterisk_request_target_test() {
  use addr <- with_server([], fn(_request, _info) {
    promise.resolve(text_response(200, ""))
  })

  use response <- promise.map(send_raw(
    addr,
    "OPTIONS * HTTP/1.1\r\nHost: localhost\r\nConnection: close\r\n\r\n",
  ))
  should.be_true(string.starts_with(response, "HTTP/1.1 200"))
}

fn with_server(
  options: List(serve_option.ServeOption),
  handler,
  run: fn(NetAddr) -> Promise(a),
) -> Promise(a) {
  let #(signal, abort) = abort_signal.new()
  let #(listening, resolve_listening) = promise.start()
  let assert Ok(server) =
    serve.serve_with(
      [
        serve_option.Port(0),
        serve_option.Hostname("127.0.0.1"),
        serve_option.Signal(signal),
        serve_option.OnListen(resolve_listening),
        ..options
      ],
      handler,
    )

  use addr <- promise.await(listening)
  use value <- promise.await(run(addr))
  abort(abort_signal.Default)
  use result <- promise.map(serve.finished(server))
  should.equal(result, Ok(Nil))
  value
}

fn url_of(addr: NetAddr, path: String) -> String {
  "http://127.0.0.1:" <> int.to_string(addr.port) <> path
}

fn text_response(status: Int, text: String) {
  response.new(status) |> response.set_body(response_body.Text(text))
}

fn stream_of(chunks: List(BitArray)) {
  let #(stream, controller) = readable_stream.controlled()
  list.each(chunks, fn(chunk) {
    let assert Ok(_) = default_controller.enqueue(controller, chunk)
  })
  let assert Ok(_) = default_controller.close(controller)
  stream
}

fn send(request) {
  request |> request.set_header("connection", "close") |> fetch.send
}

fn get(addr: NetAddr) -> Promise(#(Int, BitArray)) {
  let assert Ok(request) = request.to(url_of(addr, "/"))
  use result <- promise.await(send(request))
  read_response(result)
}

fn post(addr: NetAddr, body: BitArray) -> Promise(#(Int, BitArray)) {
  let assert Ok(request) = request.to(url_of(addr, "/"))
  use result <- promise.await(
    request
    |> request.set_method(http.Post)
    |> request.set_header("connection", "close")
    |> request.set_body(body)
    |> fetch.send_bits,
  )
  read_response(result)
}

fn read_response(result) -> Promise(#(Int, BitArray)) {
  let assert Ok(response) = result
  use result <- promise.map(fetch.read_bytes_body(response))
  let assert Ok(response.Response(status:, body:, ..)) = result
  #(status, body)
}

/// Sends a request that `fetch` would refuse to build, and returns everything
/// the server sends back.
fn send_raw(addr: NetAddr, text: String) -> Promise(String) {
  use result <- promise.await(amber.connect(addr.port))
  let assert Ok(tcp) = result
  let client = tcp_conn.to_conn(tcp)
  let data = bit_array.from_string(text)
  use result <- promise.await(conn.write(client, data))
  should.equal(result, Ok(bit_array.byte_size(data)))
  use result <- promise.map(readable_stream.read_text(conn.readable(client)))
  let assert Ok(received) = result
  received
}
