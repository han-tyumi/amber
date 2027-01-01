import amber/signal.{type Signal}
import gleam/option.{type Option}

pub type CommandOutput {
  CommandOutput(
    stdout: BitArray,
    stderr: BitArray,
    success: Bool,
    code: Int,
    signal: Option(Signal),
  )
}
