import amber
import amber/error
import amber/serve
import amber/serve/response_body
import amber/serve/serve_option
import amber/upgrade_web_socket_option.{type UpgradeWebSocketOption}
import gleam/fetch
import gleam/http/request
import gleam/http/response
import gleam/int
import gleam/javascript/promise.{type Promise}
import gleam/string
import gleam/time/duration
import gleam/uri
import gleeunit/should
import gossamer/abort_signal
import gossamer/web_socket.{
  type WebSocket, type WebSocketEvent, Binary, Disconnected, Opened, Text,
}

pub fn websocket_send_receive_test() {
  let echo_event = fn(event, socket) {
    case event {
      Text(text) -> ok(web_socket.send_text(socket, "echo: " <> text))
      _ -> Nil
    }
  }
  use url <- with_server([upgrade_web_socket_option.OnEvent(echo_event)])

  let #(received, resolve_received) = promise.start()
  let #(closed, resolve_closed) = promise.start()
  let client =
    connect(url, fn(event, socket) {
      case event {
        Opened -> ok(web_socket.send_text(socket, "hello"))
        Text(text) -> resolve_received(text)
        Disconnected(event) -> resolve_closed(event)
        _ -> Nil
      }
    })
  should.equal(web_socket.info(client).url, url)
  should.equal(web_socket.ready_state(client), web_socket.Connecting)

  use text <- promise.await(received)
  should.equal(text, "echo: hello")

  web_socket.close(client)
  use event <- promise.map(closed)
  should.equal(event.code, 1005)
  should.equal(event.clean, True)
}

pub fn websocket_binary_test() {
  let append_byte = fn(event, socket) {
    case event {
      Binary(data) -> ok(web_socket.send_binary(socket, <<data:bits, 3>>))
      _ -> Nil
    }
  }
  use url <- with_server([upgrade_web_socket_option.OnEvent(append_byte)])

  let #(received, resolve_received) = promise.start()
  let client =
    connect(url, fn(event, socket) {
      case event {
        Opened -> ok(web_socket.send_binary(socket, <<1, 2>>))
        Binary(data) -> resolve_received(data)
        _ -> Nil
      }
    })

  use data <- promise.map(received)
  should.equal(data, <<1, 2, 3>>)
  web_socket.close(client)
}

pub fn websocket_close_with_code_test() {
  let close_on_open = fn(event, socket) {
    case event {
      Opened ->
        ok(web_socket.close_with(socket, code: 1000, reason: "normal closure"))
      _ -> Nil
    }
  }
  use url <- with_server([upgrade_web_socket_option.OnEvent(close_on_open)])

  let #(closed, resolve_closed) = promise.start()
  connect(url, fn(event, _socket) {
    case event {
      Disconnected(event) -> resolve_closed(event)
      _ -> Nil
    }
  })

  use event <- promise.map(closed)
  should.equal(
    event,
    web_socket.CloseEvent(code: 1000, reason: "normal closure", clean: True),
  )
}

pub fn websocket_server_disconnected_test() {
  let #(server_closed, resolve_server_closed) = promise.start()
  let report_close = fn(event, _socket) {
    case event {
      Disconnected(event) -> resolve_server_closed(event)
      _ -> Nil
    }
  }
  use url <- with_server([upgrade_web_socket_option.OnEvent(report_close)])

  connect(url, fn(event, socket) {
    case event {
      Opened -> ok(web_socket.close_with(socket, code: 4000, reason: "done"))
      _ -> Nil
    }
  })

  use event <- promise.map(server_closed)
  should.equal(
    event,
    web_socket.CloseEvent(code: 4000, reason: "done", clean: True),
  )
}

pub fn websocket_properties_test() {
  let ping_on_open = fn(event, socket) {
    case event {
      Opened -> ok(web_socket.send_text(socket, "ping"))
      _ -> Nil
    }
  }
  use url <- with_server([upgrade_web_socket_option.OnEvent(ping_on_open)])

  let #(received, resolve_received) = promise.start()
  let client =
    connect(url, fn(event, _socket) {
      case event {
        Text(text) -> resolve_received(text)
        _ -> Nil
      }
    })
  should.equal(web_socket.buffered_amount(client), 0)
  let info = web_socket.info(client)
  should.equal(info.extensions, "")
  should.equal(info.protocol, "")

  use text <- promise.map(received)
  should.equal(text, "ping")
  web_socket.close(client)
}

pub fn websocket_upgrade_with_options_test() {
  let ignored = fn(_event, _socket) { panic as "Only the last handler runs." }
  let greet_on_open = fn(event, socket) {
    case event {
      Opened -> ok(web_socket.send_text(socket, "upgraded"))
      _ -> Nil
    }
  }
  use url <- with_server([
    upgrade_web_socket_option.IdleTimeout(duration.minutes(2)),
    upgrade_web_socket_option.OnEvent(ignored),
    upgrade_web_socket_option.OnEvent(greet_on_open),
  ])

  let #(received, resolve_received) = promise.start()
  let client =
    connect(url, fn(event, _socket) {
      case event {
        Text(text) -> resolve_received(text)
        _ -> Nil
      }
    })

  use text <- promise.map(received)
  should.equal(text, "upgraded")
  web_socket.close(client)
}

pub fn websocket_upgrade_without_options_test() {
  let #(upgraded, resolve_upgraded) = promise.start()
  use url <- with_handler(fn(request, _info) {
    let assert Ok(upgrade) = amber.upgrade_web_socket(request)
    resolve_upgraded(upgrade)
    promise.resolve(upgrade.response)
  })

  let #(opened, resolve_opened) = promise.start()
  let #(received, resolve_received) = promise.start()
  let client =
    connect(url, fn(event, _socket) {
      case event {
        Opened -> resolve_opened(Nil)
        Text(text) -> resolve_received(text)
        _ -> Nil
      }
    })

  use upgrade <- promise.await(upgraded)
  should.equal(upgrade.response.status, 101)
  should.be_ok(response.get_header(upgrade.response, "sec-websocket-accept"))

  use _ <- promise.await(opened)
  should.equal(web_socket.send_text(upgrade.socket, "sent"), Ok(Nil))
  use text <- promise.map(received)
  should.equal(text, "sent")
  web_socket.close(client)
}

pub fn websocket_upgrade_refused_test() {
  let #(upgraded, resolve_upgraded) = promise.start()
  use url <- with_handler(fn(request, _info) {
    resolve_upgraded(amber.upgrade_web_socket(request))
    response.new(400)
    |> response.set_body(response_body.Text(""))
    |> promise.resolve
  })

  let assert Ok(request) = request.to(string.replace(url, "ws://", "http://"))
  use _ <- promise.await(fetch.send(request))
  use upgrade <- promise.map(upgraded)
  let assert Error(error.Other(_)) = upgrade
}

fn with_server(
  options: List(UpgradeWebSocketOption),
  run: fn(String) -> Promise(a),
) -> Promise(a) {
  with_handler(
    fn(request, _info) {
      let assert Ok(upgrade) = amber.upgrade_web_socket_with(request, options)
      promise.resolve(upgrade.response)
    },
    run,
  )
}

fn with_handler(handler, run: fn(String) -> Promise(a)) -> Promise(a) {
  let #(signal, abort) = abort_signal.new()
  let #(listening, resolve_listening) = promise.start()
  let assert Ok(server) =
    serve.serve_with(
      [
        serve_option.Port(0),
        serve_option.Hostname("127.0.0.1"),
        serve_option.Signal(signal),
        serve_option.OnListen(resolve_listening),
      ],
      handler,
    )

  use addr <- promise.await(listening)
  let url = "ws://127.0.0.1:" <> int.to_string(addr.port) <> "/"
  use value <- promise.await(run(url))
  abort(abort_signal.Default)
  use result <- promise.map(serve.finished(server))
  should.equal(result, Ok(Nil))
  value
}

fn connect(
  url: String,
  on_event: fn(WebSocketEvent, WebSocket) -> Nil,
) -> WebSocket {
  let assert Ok(uri) = uri.parse(url)
  let assert Ok(socket) =
    web_socket.new(uri)
    |> web_socket.with_on_event(on_event)
    |> web_socket.build
  socket
}

fn ok(result) {
  let assert Ok(value) = result
  value
}
