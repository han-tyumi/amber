import {
  type Duration$,
  to_seconds_and_nanoseconds,
} from "$/gleam_time/gleam/time/duration.mjs";
import {
  from_unix_seconds_and_nanoseconds,
  type Timestamp$,
  to_unix_seconds_and_nanoseconds,
} from "$/gleam_time/gleam/time/timestamp.mjs";

const millisecondsPerSecond = 1_000;
const nanosecondsPerMillisecond = 1_000_000;
const nanosecondsPerSecond = 1_000_000_000;

export function toTimestamp(date: Date): Timestamp$ {
  const milliseconds = date.getTime();
  const seconds = Math.floor(milliseconds / millisecondsPerSecond);
  return from_unix_seconds_and_nanoseconds(
    seconds,
    (milliseconds - seconds * millisecondsPerSecond) *
      nanosecondsPerMillisecond,
  );
}

/**
 * Converts a `Timestamp` to a `Date`, dropping anything below a millisecond.
 *
 * @throws {RangeError} When a `Date` cannot represent the timestamp.
 */
export function fromTimestamp(timestamp: Timestamp$): Date {
  const [seconds, nanoseconds] = to_unix_seconds_and_nanoseconds(timestamp);
  const date = new Date(
    seconds * millisecondsPerSecond +
      Math.floor(nanoseconds / nanosecondsPerMillisecond),
  );
  if (Number.isNaN(date.getTime())) {
    throw new RangeError("Timestamp is out of range");
  }
  return date;
}

export function toSeconds(duration: Duration$): number {
  const [seconds, nanoseconds] = to_seconds_and_nanoseconds(duration);
  return seconds + nanoseconds / nanosecondsPerSecond;
}
