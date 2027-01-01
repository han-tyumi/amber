import type * as $stdin from "$/amber/amber/stdin.mjs";
import { fromPromise, fromThrows } from "~/amber/error.ts";
import { toArray } from "~/utils/list.ts";
import { toOption } from "~/utils/option.ts";
import { toBitArrayReadable } from "~/utils/stream.ts";
import { toSetRawOptions } from "./set_raw.ts";

export const read: typeof $stdin.read = (p) => {
  return fromPromise(Deno.stdin.read(p).then(toOption));
};

export const read_sync: typeof $stdin.read_sync = (p) => {
  return fromThrows(() => toOption(Deno.stdin.readSync(p)));
};

export const close: typeof $stdin.close = () => {
  return fromThrows(() => {
    Deno.stdin.close();
  });
};

export const readable: typeof $stdin.readable = () => {
  return toBitArrayReadable(Deno.stdin.readable);
};

export const set_raw: typeof $stdin.set_raw = (mode) => {
  return fromThrows(() => {
    Deno.stdin.setRaw(mode);
  });
};

export const set_raw_with: typeof $stdin.set_raw_with = (mode, options) => {
  return fromThrows(() => {
    Deno.stdin.setRaw(
      mode,
      toSetRawOptions(toArray(options)) as Deno.SetRawOptions,
    );
  });
};

export const is_terminal: typeof $stdin.is_terminal = () => {
  return Deno.stdin.isTerminal();
};
