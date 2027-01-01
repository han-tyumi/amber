import type * as $serve from "$/amber/amber/serve.mjs";
import * as $serveHandlerInfo from "$/amber/amber/serve/serve_handler_info.mjs";
import * as $serveOption from "$/amber/amber/serve/serve_option.mjs";
import { FetchError$UnableToReadBody } from "$/gleam_fetch/gleam/fetch.mjs";
import * as $request from "$/gleam_http/gleam/http/request.mjs";
import { Result$Error, Result$Ok } from "$/prelude.mjs";
import { fromPromise, fromThrows, toError$ } from "~/amber/error.ts";
import { fromResponse$, toRequest$ } from "~/amber/http.ts";
import { toNetAddr } from "~/amber/net_addr.ts";
import { toArray } from "~/utils/list.ts";
import { toBitArrayReadable } from "~/utils/stream.ts";

export type HttpServer$ = Deno.HttpServer<Deno.NetAddr>;

function toServeHandlerInfo(info: Deno.ServeHandlerInfo<Deno.NetAddr>) {
  return $serveHandlerInfo.ServeHandlerInfo$ServeHandlerInfo(
    toNetAddr(info.remoteAddr),
    info.completed.then(() => undefined),
  );
}

function toServeHandler(
  handler: Parameters<typeof $serve.serve>[0],
): Deno.ServeHandler<Deno.NetAddr> {
  return async (request, info) =>
    fromResponse$(
      await handler(toRequest$(request), toServeHandlerInfo(info)),
    );
}

type ServeOptions = Deno.ServeTcpOptions & Partial<Deno.TlsCertifiedKeyPem>;

function toServeOptions(
  options: $serveOption.ServeOption$[],
): ServeOptions {
  const result: ServeOptions = {};
  for (const option of options) {
    if ($serveOption.ServeOption$isPort(option)) {
      result.port = $serveOption.ServeOption$Port$0(option);
    } else if ($serveOption.ServeOption$isHostname(option)) {
      result.hostname = $serveOption.ServeOption$Hostname$0(option);
    } else if ($serveOption.ServeOption$isSignal(option)) {
      result.signal = $serveOption.ServeOption$Signal$0(option);
    } else if ($serveOption.ServeOption$isOnListen(option)) {
      const callback = $serveOption.ServeOption$OnListen$0(option);
      result.onListen = (addr) => callback(toNetAddr(addr));
    } else if ($serveOption.ServeOption$isOnError(option)) {
      const callback = $serveOption.ServeOption$OnError$0(option);
      result.onError = (error) => fromResponse$(callback(toError$(error)));
    } else if ($serveOption.ServeOption$isReusePort(option)) {
      result.reusePort = true;
    } else if ($serveOption.ServeOption$isCert(option)) {
      result.cert = $serveOption.ServeOption$Cert$0(option);
    } else if ($serveOption.ServeOption$isKey(option)) {
      result.key = $serveOption.ServeOption$Key$0(option);
    }
  }
  return result;
}

export const finished: typeof $serve.finished = (server) => {
  return fromPromise(server.finished.then(() => undefined));
};

export const addr: typeof $serve.addr = (server) => {
  return toNetAddr(server.addr);
};

export const ref: typeof $serve.ref = (server) => {
  server.ref();
};

export const unref: typeof $serve.unref = (server) => {
  server.unref();
};

export const shutdown: typeof $serve.shutdown = (server) => {
  return fromPromise(server.shutdown().then(() => undefined));
};

export const serve: typeof $serve.serve = (handler) => {
  return fromThrows(() => Deno.serve(toServeHandler(handler)));
};

export const serve_with: typeof $serve.serve_with = (options, handler) => {
  return fromThrows(() =>
    Deno.serve(toServeOptions(toArray(options)), toServeHandler(handler))
  );
};

export const stream_body: typeof $serve.stream_body = (request) => {
  const source: Request | Response = $request.Request$Request$body(request);
  if (source.bodyUsed || source.body?.locked) {
    return Result$Error(FetchError$UnableToReadBody());
  }
  return Result$Ok(toBitArrayReadable(source.body ?? new Blob().stream()));
};
