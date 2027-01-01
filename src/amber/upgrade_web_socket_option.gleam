import gleam/time/duration.{type Duration}
import gossamer/web_socket.{type WebSocket, type WebSocketEvent}

pub type UpgradeWebSocketOption {
  /// Sets the `.protocol` property on the client side web socket to the
  /// value provided here, which should be one of the strings specified in the
  /// `protocols` parameter when requesting the web socket. This is intended
  /// for clients and servers to specify sub-protocols to use to communicate to
  /// each other.
  ///
  Protocol(String)
  /// If the client does not respond to this frame with a `pong` within the
  /// timeout specified, the connection is deemed unhealthy and is closed. The
  /// `Errored` and `Disconnected` events will be emitted.
  ///
  /// The default is 30 seconds. Set to an empty duration to disable timeouts.
  ///
  IdleTimeout(Duration)
  /// Handles every event of the connection. The handler also receives the
  /// socket, so it can reply.
  ///
  /// Events can't be observed without this option, because a handler can't be
  /// added to a socket once it exists. If it is given more than once, only the
  /// last handler runs.
  ///
  OnEvent(fn(WebSocketEvent, WebSocket) -> Nil)
}
