import type * as $conn from "$/amber/amber/conn.mjs";
import { fromPromise, fromThrows } from "~/amber/error.ts";
import { toNetAddr } from "~/amber/net_addr.ts";
import { fromBitArray } from "~/utils/bit_array.ts";
import { toOption } from "~/utils/option.ts";
import { toBitArrayReadable, toBitArrayWritable } from "~/utils/stream.ts";

export type Conn$ = Deno.Conn<Deno.NetAddr>;

export const read: typeof $conn.read = (conn, p) => {
  return fromPromise(conn.read(p).then(toOption));
};

export const write: typeof $conn.write = (conn, p) => {
  return fromPromise(conn.write(fromBitArray(p)));
};

export const close: typeof $conn.close = (conn) => {
  return fromThrows(() => {
    conn.close();
  });
};

export const local_addr: typeof $conn.local_addr = (conn) => {
  return toNetAddr(conn.localAddr as Deno.NetAddr);
};

export const remote_addr: typeof $conn.remote_addr = (conn) => {
  return toNetAddr(conn.remoteAddr as Deno.NetAddr);
};

export const close_write: typeof $conn.close_write = (conn) => {
  return fromPromise(conn.closeWrite().then(() => undefined));
};

export const ref: typeof $conn.ref = (conn) => {
  conn.ref();
};

export const unref: typeof $conn.unref = (conn) => {
  conn.unref();
};

export const readable: typeof $conn.readable = (conn) => {
  return toBitArrayReadable(conn.readable);
};

export const writable: typeof $conn.writable = (conn) => {
  return toBitArrayWritable(conn.writable);
};
