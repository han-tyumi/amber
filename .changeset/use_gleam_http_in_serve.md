---
default: major
---

# Use `gleam_http` requests and responses in `amber/serve`

A handler now receives a `Request(FetchBody)` from `gleam/http/request` and
returns a promise of a `Response(ResponseBody)` from `gleam/http/response`.
`serve_option.OnError` returns a `Response(ResponseBody)` too.

- Build responses with the new `amber/response_body`: `Text`, `Bytes`, `Stream`,
  or `Fetched` to pass on a body from `gleam/fetch`.
- Read request bodies with the new `serve.read_text_body`,
  `serve.read_bytes_body` and `serve.read_json_body`, or as a stream with
  `serve.stream_body`.
- Requests can't be read as form data or a blob any more, and their abort signal
  is gone. `ServeHandlerInfo.completed` still tells when the response was sent.

```gleam
serve.serve(fn(_request, _info) {
  response.new(200)
  |> response.set_body(response_body.Text("Hello, world!"))
  |> promise.resolve
})
```
