#!/usr/bin/env -S deno run -A
// Measures the oldest Deno on which `gleam test` passes, records it in
// runtime.toml, and copies it into the README badge.
//
// Usage: scripts/deno_floor.ts [--check]
//   (no flag)  Tests the recorded floor and the versions next to it, moving
//              the floor up or down as needed. Needs a fresh `just build`.
//              Versions that cannot be run are skipped, and the floor only
//              moves up while the tests pass on the Deno running this script.
//   --check    Writes nothing, and fails when the README badge differs from
//              runtime.toml.
//
// The floor is only as good as the tests: a behaviour that differs between
// Deno versions shows up only when a test exercises it.

import { copy, emptyDir } from "@std/fs";
import { fromFileUrl, join } from "@std/path";
// deno-lint-ignore no-external-import -- A Node built-in, not a remote module.
import { stripVTControlCharacters } from "node:util";

const ROOT = fromFileUrl(new URL("../", import.meta.url));
const FLOORS_FILE = join(ROOT, "runtime.toml");
const README_FILE = join(ROOT, "README.md");

// Tests run in a copy of the package, because older Deno releases cannot read
// the repository's deno.lock. The lockfile is not part of the Hex package.
const PROBE_DIR = join(ROOT, "build", "deno-floor");
const PROBE_PATHS = [
  "src",
  "test",
  "gleam.toml",
  "manifest.toml",
  "build/dev",
  "build/packages",
];
const PROBE_TIMEOUT_SECS = 120;
const FAILURE_OUTPUT_LINES = 15;

const RECORDED_FLOOR = /^deno *= *"([^"]*)"/m;
const BADGE_LINE = /^\[!\[Deno >= .*$/m;
const BADGE_VERSIONS = [/(?<=Deno >= )[\d.]+/, /(?<=%3E%3D%20)[\d.]+/];

// A run that dies quietly can exit 0, so a pass also needs gleeunit's summary.
const PASSING_SUMMARY = /\b0 failures\b|passed, no failures/;
const STABLE_VERSION = /^2\.\d+\.\d+$/;

const decoder = new TextDecoder();

function recordedFloor(toml: string): string {
  const floor = toml.match(RECORDED_FLOOR)?.[1];
  if (!floor) throw new Error("runtime.toml records no Deno floor");
  return floor;
}

function withBadgeFloor(readme: string, floor: string): string {
  const badge = readme.match(BADGE_LINE)?.[0];
  if (!badge || !BADGE_VERSIONS.every((version) => version.test(badge))) {
    throw new Error("README.md has no `[![Deno >= ...` badge line to update");
  }
  const updated = BADGE_VERSIONS.reduce(
    (line, version) => line.replace(version, floor),
    badge,
  );
  return readme.replace(BADGE_LINE, () => updated);
}

/** Finds an executable on `PATH`. */
function which(name: string): string | undefined {
  for (const directory of (Deno.env.get("PATH") ?? "").split(":")) {
    if (!directory) continue;
    try {
      if (Deno.statSync(join(directory, name)).isFile) {
        return join(directory, name);
      }
    } catch {
      // Not in this directory.
    }
  }
  return undefined;
}

// Deno cannot kill the whole process tree a test run spawns, so the time limit
// is delegated to `timeout`, which signals the process group.
const timeout = which("timeout") ?? which("gtimeout");

async function run([command, ...args]: string[], { cwd = ROOT } = {}) {
  const { success, stdout, stderr } = await new Deno.Command(command, {
    args,
    cwd,
    stdout: "piped",
    stderr: "piped",
  }).output();
  const output = decoder.decode(stdout);
  return {
    success,
    stdout: output,
    combined: `${output}\n${decoder.decode(stderr)}`,
  };
}

/** Stable Deno 2 releases known to mise, oldest first. */
async function stableVersions(): Promise<string[]> {
  const listed = await run(["mise", "ls-remote", "deno"]);
  if (!listed.success) {
    throw new Error(`mise ls-remote deno failed:\n${listed.combined}`);
  }
  return listed.stdout
    .split("\n")
    .map((line) => line.trim())
    .filter((line) => STABLE_VERSION.test(line))
    .toSorted((left, right) =>
      left.localeCompare(right, undefined, { numeric: true })
    );
}

async function prepareProbeCopy() {
  await emptyDir(PROBE_DIR);
  await Promise.all(
    PROBE_PATHS.map((path) => copy(join(ROOT, path), join(PROBE_DIR, path))),
  );
  await Deno.writeTextFile(join(PROBE_DIR, "deno.json"), '{ "lock": false }\n');
}

function miseExec(version: string): string[] {
  return ["mise", "exec", `deno@${version}`, "--"];
}

/** Why mise cannot run a Deno version, or `undefined` when it can. */
async function unrunnable(version: string) {
  const installed = await run(["mise", "install", `deno@${version}`]);
  if (!installed.success) {
    return { reason: "could not install", output: installed.combined };
  }

  const active = await run(
    [...miseExec(version), "deno", "eval", "console.log(Deno.version.deno)"],
    { cwd: PROBE_DIR },
  );
  const reported = active.stdout.trim();
  if (reported === version) return undefined;
  return {
    reason: reported ? `reports ${reported}` : "could not run",
    output: active.combined,
  };
}

/**
 * Whether the tests pass on one Deno version. A version that cannot be run says
 * nothing about the floor, so it gives `undefined`, or throws when `required`.
 */
async function testsPass(
  version: string,
  { required = false, outputLines = FAILURE_OUTPUT_LINES } = {},
): Promise<boolean | undefined> {
  const problem = await unrunnable(version);
  if (problem) {
    if (required) {
      throw new Error(
        `Cannot run Deno ${version}: ${problem.reason}\n${problem.output}`,
      );
    }
    console.log(`  ${version.padEnd(8)} skipped (${problem.reason})`);
    return undefined;
  }

  const limit = timeout ? [timeout, String(PROBE_TIMEOUT_SECS)] : [];
  const tests = await run(
    [...limit, ...miseExec(version), "gleam", "test"],
    { cwd: PROBE_DIR },
  );
  const output = stripVTControlCharacters(tests.combined);
  const passed = tests.success && PASSING_SUMMARY.test(output);
  console.log(`  ${version.padEnd(8)} ${passed ? "pass" : "fail"}`);
  if (!passed) {
    const lastLines = output.trimEnd().split("\n").slice(-outputLines);
    console.log(lastLines.map((line) => `    ${line}`).join("\n"));
  }
  return passed;
}

/** Finds the floor, starting from the recorded one. */
async function measureFloor(recorded: string): Promise<string> {
  const versions = await stableVersions();
  const start = versions.indexOf(recorded);
  if (start < 0) throw new Error(`mise lists no stable Deno ${recorded}`);

  if (!(await testsPass(recorded, { required: true }))) {
    // Tests that fail for another reason would push the floor up past it.
    const running = Deno.version.deno;
    const options = { required: true, outputLines: Infinity };
    if (!(await testsPass(running, options))) {
      throw new Error(
        `The tests also fail on Deno ${running}, which runs this script ` +
          `(pinned in .tool-versions), so the floor is not moved`,
      );
    }
    for (const version of versions.slice(start + 1)) {
      // Test runs share fixed ports, so they cannot overlap.
      // deno-lint-ignore no-await-in-loop
      if (await testsPass(version)) return version;
    }
    throw new Error(`No Deno from ${recorded} on passes the tests`);
  }

  let floor = recorded;
  for (const version of versions.slice(0, start).toReversed()) {
    // Test runs share fixed ports, so they cannot overlap.
    // deno-lint-ignore no-await-in-loop
    const passed = await testsPass(version);
    if (passed === false) break;
    if (passed) floor = version;
  }
  return floor;
}

const unknownArgs = Deno.args.filter((argument) => argument !== "--check");
if (unknownArgs.length > 0) {
  console.error(`Unknown argument: ${unknownArgs.join(" ")}`);
  Deno.exit(1);
}

const toml = await Deno.readTextFile(FLOORS_FILE);
const readme = await Deno.readTextFile(README_FILE);
const recorded = recordedFloor(toml);
const recordedReadme = withBadgeFloor(readme, recorded);

if (Deno.args.includes("--check")) {
  if (recordedReadme !== readme) {
    console.error(
      `The README badge differs from the Deno floor in runtime.toml ` +
        `(${recorded}). Run \`just floors\`.`,
    );
    Deno.exit(1);
  }
} else {
  if (!timeout) {
    console.warn(
      "No `timeout` command found (GNU coreutils): a hung test run will block.",
    );
  }
  console.log(`Recorded Deno floor: ${recorded}`);
  await prepareProbeCopy();
  const floor = await measureFloor(recorded);
  await Deno.writeTextFile(
    FLOORS_FILE,
    toml.replace(RECORDED_FLOOR, `deno = "${floor}"`),
  );
  await Deno.writeTextFile(README_FILE, withBadgeFloor(readme, floor));
  console.log(`Deno floor: ${floor}`);
}
