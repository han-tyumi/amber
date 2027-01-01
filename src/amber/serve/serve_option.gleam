import amber/error.{type Error}
import amber/net_addr.{type NetAddr}
import amber/serve/response_body.{type ResponseBody}
import gleam/http/response.{type Response}
import gossamer/abort_signal.{type AbortSignal}

pub type ServeOption {
  Port(Int)
  Hostname(String)
  /// PEM-encoded TLS certificate for HTTPS.
  ///
  Cert(String)
  /// PEM-encoded TLS private key for HTTPS.
  ///
  Key(String)
  ReusePort
  Signal(AbortSignal)
  OnListen(fn(NetAddr) -> Nil)
  /// Builds the response to send when the handler fails, or when the response
  /// it returned can't be sent, such as one with an invalid status.
  ///
  OnError(fn(Error) -> Response(ResponseBody))
}
