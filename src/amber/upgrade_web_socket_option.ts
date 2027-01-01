import * as $option from "$/amber/amber/upgrade_web_socket_option.mjs";
import { toSeconds } from "~/utils/time.ts";

export interface UpgradeWebSocketOptions extends Deno.UpgradeWebSocketOptions {
  onEvent?: Parameters<typeof $option.UpgradeWebSocketOption$OnEvent>[0];
}

export function toUpgradeWebSocketOptions(
  options: $option.UpgradeWebSocketOption$[],
): UpgradeWebSocketOptions {
  const result: UpgradeWebSocketOptions = {};

  for (const option of options) {
    if ($option.UpgradeWebSocketOption$isProtocol(option)) {
      result.protocol = $option.UpgradeWebSocketOption$Protocol$0(option);
    } else if ($option.UpgradeWebSocketOption$isIdleTimeout(option)) {
      result.idleTimeout = toSeconds(
        $option.UpgradeWebSocketOption$IdleTimeout$0(option),
      );
    } else if ($option.UpgradeWebSocketOption$isOnEvent(option)) {
      result.onEvent = $option.UpgradeWebSocketOption$OnEvent$0(option);
    }
  }

  return result;
}
