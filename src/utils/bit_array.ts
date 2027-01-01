import { pad_to_bytes } from "$/gleam_stdlib/gleam/bit_array.mjs";
import {
  type BitArray,
  BitArray$BitArray,
  BitArray$BitArray$data,
  toBitArray as joinSegments,
} from "$/prelude.mjs";

export function toBitArray(bytes: Uint8Array): BitArray {
  return BitArray$BitArray(bytes);
}

/**
 * Copies a slice that starts partway through a byte, since
 * `BitArray$BitArray$data` ignores the bit offset of its argument.
 */
function toByteAligned(bitArray: BitArray): BitArray {
  return bitArray.bitOffset === 0
    ? bitArray
    : joinSegments([new Uint8Array(), bitArray]);
}

/**
 * Returns the bytes of a `BitArray`. A partial last byte is padded with zero
 * bits.
 */
export function fromBitArray(bitArray: BitArray): Uint8Array<ArrayBuffer> {
  const view = BitArray$BitArray$data(toByteAligned(pad_to_bytes(bitArray)));

  // @ts-expect-error The bytes of a `BitArray` are never in shared memory.
  return new Uint8Array(view.buffer, view.byteOffset, view.byteLength);
}
