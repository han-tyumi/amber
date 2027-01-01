import amber/serve/response_body.{type ResponseBody}
import gleam/http/response.{type Response}
import gossamer/web_socket.{type WebSocket}

/// The object returned from `amber.upgrade_web_socket`.
///
pub type WebSocketUpgrade {
  WebSocketUpgrade(
    /// The response object that represents the HTTP response to the client,
    /// which should be used to respond to the request for the upgrade to be
    /// successful. Changes to its status or headers have no effect.
    ///
    response: Response(ResponseBody),
    /// The `WebSocket` interface to communicate to the client via a web
    /// socket. Its events go to the handler set with
    /// [`OnEvent`](./upgrade_web_socket_option.html#UpgradeWebSocketOption).
    ///
    socket: WebSocket,
  )
}
