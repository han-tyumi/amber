import * as dict$ from "$/gleam_stdlib/gleam/dict.mjs";
import { fromArray } from "~/utils/list.ts";

export function toObjectWithMap<K extends string | number | symbol, V, VV>(
  dict: dict$.Dict$<K, V>,
  map: (value: V) => VV,
): Record<K, VV> {
  const acc = {} as Record<K, VV>;
  dict$.each(dict, (key: K, value: V) => {
    acc[key] = map(value);
  });
  return acc;
}

export function toObject<K extends string | number | symbol, V>(
  dict: dict$.Dict$<K, V>,
): Record<K, V> {
  return toObjectWithMap(dict, (value: V) => value);
}

export function fromObject<V>(
  object: Record<string, V>,
): dict$.Dict$<string, V> {
  return dict$.from_list(fromArray(Object.entries(object)));
}
