import type * as $stderr from "$/amber/amber/stderr.mjs";
import { fromPromise, fromThrows } from "~/amber/error.ts";
import { fromBitArray } from "~/utils/bit_array.ts";
import { toBitArrayWritable } from "~/utils/stream.ts";

export const write: typeof $stderr.write = (p) => {
  return fromPromise(Deno.stderr.write(fromBitArray(p)));
};

export const write_sync: typeof $stderr.write_sync = (p) => {
  return fromThrows(() => Deno.stderr.writeSync(fromBitArray(p)));
};

export const close: typeof $stderr.close = () => {
  return fromThrows(() => {
    Deno.stderr.close();
  });
};

export const writable: typeof $stderr.writable = () => {
  return toBitArrayWritable(Deno.stderr.writable);
};

export const is_terminal: typeof $stderr.is_terminal = () => {
  return Deno.stderr.isTerminal();
};
