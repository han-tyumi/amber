---
default: major
---

# Receive server WebSocket events with `OnEvent`

gossamer 10 can't add handlers to a socket that already exists. Pass the new
`upgrade_web_socket_option.OnEvent` to `amber.upgrade_web_socket_with` to
receive messages and other events. A socket from `amber.upgrade_web_socket` can
only send and close.

Both functions now take a `Request(FetchBody)`, and the `response` of a
`WebSocketUpgrade` is a `Response(ResponseBody)`.
