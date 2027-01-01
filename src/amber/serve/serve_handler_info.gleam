import amber/net_addr.{type NetAddr}
import gleam/javascript/promise.{type Promise}

pub type ServeHandlerInfo {
  ServeHandlerInfo(remote_addr: NetAddr, completed: Promise(Nil))
}
