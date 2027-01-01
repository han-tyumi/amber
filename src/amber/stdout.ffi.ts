import type * as $stdout from "$/amber/amber/stdout.mjs";
import { fromPromise, fromThrows } from "~/amber/error.ts";
import { fromBitArray } from "~/utils/bit_array.ts";
import { toBitArrayWritable } from "~/utils/stream.ts";

export const write: typeof $stdout.write = (p) => {
  return fromPromise(Deno.stdout.write(fromBitArray(p)));
};

export const write_sync: typeof $stdout.write_sync = (p) => {
  return fromThrows(() => Deno.stdout.writeSync(fromBitArray(p)));
};

export const close: typeof $stdout.close = () => {
  return fromThrows(() => {
    Deno.stdout.close();
  });
};

export const writable: typeof $stdout.writable = () => {
  return toBitArrayWritable(Deno.stdout.writable);
};

export const is_terminal: typeof $stdout.is_terminal = () => {
  return Deno.stdout.isTerminal();
};
