import type * as $childProcess from "$/amber/amber/child_process.mjs";
import { toCommandOutputType } from "~/amber/command/command_output.ts";
import { toCommandStatusType } from "~/amber/command/command_status.ts";
import { fromPromise, fromThrows } from "~/amber/error.ts";
import { toSignal } from "~/amber/signal.ts";
import { toBitArrayReadable, toBitArrayWritable } from "~/utils/stream.ts";

export type ChildProcess$ = Deno.ChildProcess;

export const stdin: typeof $childProcess.stdin = (
  process: Deno.ChildProcess,
) => {
  return fromThrows(() => toBitArrayWritable(process.stdin));
};

export const stdout: typeof $childProcess.stdout = (
  process: Deno.ChildProcess,
) => {
  return fromThrows(() => toBitArrayReadable(process.stdout));
};

export const stderr: typeof $childProcess.stderr = (
  process: Deno.ChildProcess,
) => {
  return fromThrows(() => toBitArrayReadable(process.stderr));
};

export const pid: typeof $childProcess.pid = (process: Deno.ChildProcess) => {
  return process.pid;
};

export const status: typeof $childProcess.status = (
  process: Deno.ChildProcess,
) => {
  return fromPromise(process.status.then(toCommandStatusType));
};

export const output: typeof $childProcess.output = (
  process: Deno.ChildProcess,
) => {
  return fromPromise(process.output().then(toCommandOutputType));
};

export const kill: typeof $childProcess.kill = (
  process: Deno.ChildProcess,
) => {
  return fromThrows(() => process.kill());
};

export const kill_with: typeof $childProcess.kill_with = (
  process: Deno.ChildProcess,
  signal,
) => {
  return fromThrows(() => process.kill(toSignal(signal)));
};

export const ref: typeof $childProcess.ref = (
  process: Deno.ChildProcess,
) => {
  process.ref();
  return process;
};

export const unref: typeof $childProcess.unref = (
  process: Deno.ChildProcess,
) => {
  process.unref();
  return process;
};

export const using_: typeof $childProcess.using = async <T>(
  process: Deno.ChildProcess,
  fun: (process: Deno.ChildProcess) => Promise<T>,
) => {
  await using usedProcess = process;
  return fun(usedProcess);
};
