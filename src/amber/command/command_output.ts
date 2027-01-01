import { CommandOutput$CommandOutput } from "$/amber/amber/command/command_output.mjs";
import * as $option from "$/gleam_stdlib/gleam/option.mjs";
import { toSignalType } from "~/amber/signal.ts";
import { toBitArray } from "~/utils/bit_array.ts";
import { toOption } from "~/utils/option.ts";

export function toCommandOutputType(output: Deno.CommandOutput) {
  return CommandOutput$CommandOutput(
    toBitArray(output.stdout),
    toBitArray(output.stderr),
    output.success,
    output.code,
    $option.map(toOption(output.signal), toSignalType),
  );
}
