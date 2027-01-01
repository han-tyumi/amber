import type { UpgradeWebSocketOption$ } from "$/amber/amber/upgrade_web_socket_option.mjs";
import * as $upgrade from "$/amber/amber/web_socket_upgrade.mjs";
import type { FetchBody$ } from "$/gleam_fetch/gleam/fetch.mjs";
import * as $request from "$/gleam_http/gleam/http/request.mjs";
import * as $webSocket from "$/gossamer/gossamer/web_socket.mjs";
import { toUpgradeResponse$ } from "~/amber/http.ts";
import {
  toUpgradeWebSocketOptions,
  type UpgradeWebSocketOptions,
} from "~/amber/upgrade_web_socket_option.ts";
import { toBitArray } from "~/utils/bit_array.ts";

function toMessageEvent(
  data: string | ArrayBuffer,
): $webSocket.WebSocketEvent$ {
  return typeof data === "string"
    ? $webSocket.WebSocketEvent$Text(data)
    : $webSocket.WebSocketEvent$Binary(toBitArray(new Uint8Array(data)));
}

function listen(
  socket: WebSocket,
  onEvent: NonNullable<UpgradeWebSocketOptions["onEvent"]>,
): void {
  socket.onopen = () => onEvent($webSocket.WebSocketEvent$Opened(), socket);
  socket.onmessage = (event) => onEvent(toMessageEvent(event.data), socket);
  socket.onerror = () => onEvent($webSocket.WebSocketEvent$Errored(), socket);
  socket.onclose = (event) =>
    onEvent(
      $webSocket.WebSocketEvent$Disconnected(
        $webSocket.CloseEvent$CloseEvent(
          event.code,
          event.reason,
          event.wasClean,
        ),
      ),
      socket,
    );
}

export function upgradeWebSocket(
  request: $request.Request$<FetchBody$>,
  options: UpgradeWebSocketOption$[] = [],
): $upgrade.WebSocketUpgrade$ {
  const { onEvent, ...denoOptions } = toUpgradeWebSocketOptions(options);
  const { response, socket } = Deno.upgradeWebSocket(
    $request.Request$Request$body(request),
    denoOptions,
  );

  socket.binaryType = "arraybuffer";
  if (onEvent) listen(socket, onEvent);

  return $upgrade.WebSocketUpgrade$WebSocketUpgrade(
    toUpgradeResponse$(response),
    socket,
  );
}
