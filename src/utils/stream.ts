import type { BitArray } from "$/prelude.mjs";
import { fromBitArray, toBitArray } from "~/utils/bit_array.ts";

const readableWrappers = new WeakMap<
  ReadableStream<Uint8Array>,
  ReadableStream<BitArray>
>();

const writableWrappers = new WeakMap<
  WritableStream<Uint8Array>,
  WritableStream<BitArray>
>();

/**
 * Wraps a byte stream as a stream of `BitArray` chunks. The source is locked
 * by the first read rather than by the wrapping, and wrapping the same source
 * again returns the same stream.
 */
export function toBitArrayReadable(
  source: ReadableStream<Uint8Array>,
): ReadableStream<BitArray> {
  const existing = readableWrappers.get(source);
  if (existing) return existing;

  let reader: ReadableStreamDefaultReader<Uint8Array> | undefined;
  const wrapper = new ReadableStream<BitArray>({
    async pull(controller) {
      reader ??= source.getReader();
      const result = await reader.read();
      if (result.done) {
        reader.releaseLock();
        controller.close();
        return;
      }
      controller.enqueue(toBitArray(result.value));
    },
    cancel(reason) {
      return (reader ?? source).cancel(reason);
    },
  }, { highWaterMark: 0 });

  readableWrappers.set(source, wrapper);
  return wrapper;
}

/**
 * Wraps a byte stream so that `BitArray` chunks can be written to it. The
 * target is locked by the first write rather than by the wrapping, and
 * wrapping the same target again returns the same stream.
 */
export function toBitArrayWritable(
  target: WritableStream<Uint8Array>,
): WritableStream<BitArray> {
  const existing = writableWrappers.get(target);
  if (existing) return existing;

  let writer: WritableStreamDefaultWriter<Uint8Array> | undefined;
  const wrapper = new WritableStream<BitArray>({
    write(chunk) {
      writer ??= target.getWriter();
      return writer.write(fromBitArray(chunk));
    },
    close() {
      return (writer ?? target).close();
    },
    abort(reason) {
      return (writer ?? target).abort(reason);
    },
  });

  writableWrappers.set(target, wrapper);
  return wrapper;
}

/**
 * Unwraps a stream of `BitArray` chunks to a byte stream, locking the source.
 *
 * @throws {TypeError} When the source is already locked.
 */
export function fromBitArrayReadable(
  source: ReadableStream<BitArray>,
): ReadableStream<Uint8Array<ArrayBuffer>> {
  return source.pipeThrough(
    new TransformStream<BitArray, Uint8Array<ArrayBuffer>>({
      transform(chunk, controller) {
        controller.enqueue(fromBitArray(chunk));
      },
    }),
  );
}
