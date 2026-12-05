import assert from "node:assert/strict";
import test from "node:test";
import { extractErrorLines, summarizeInstallFailure } from "../src/shared/install-failure.mjs";

const noisyPrefix = [
  "npm warn Unknown env config \"global-ignore-file\". This will stop working in the next major version of npm.",
  "npm warn EBADENGINE Unsupported engine {",
  "    Updating crates.io index",
  " Downloading crates ...",
  "  Downloaded atomic-waker v1.1.2",
  "  Downloaded futures-task v0.3.34",
  "   Compiling proc-macro2 v1.0.107",
].join("\n");

test("detects a missing MSVC linker behind cargo download noise", () => {
  const output = `${noisyPrefix}\nerror: linker \`link.exe\` not found\n  |\n  = note: program not found\n\nnote: the msvc targets depend on the msvc linker but \`link.exe\` was not found\nerror: could not compile \`proc-macro2\` (build script) due to 1 previous error`;
  const failure = summarizeInstallFailure(output);
  assert.equal(failure.code, "msvc-linker-missing");
  assert.match(failure.hint, /Build Tools/);
  assert.ok(failure.errorLines.every((line) => !/Downloaded|npm warn/.test(line)));
  assert.ok(failure.errorLines.some((line) => /link\.exe/.test(line)));
});

test("detects network failures", () => {
  const failure = summarizeInstallFailure(`${noisyPrefix}\nerror: failed to download from \`https://static.crates.io/crates/tokio\``);
  assert.equal(failure.code, "network");
});

test("unknown failures keep a short message without download noise", () => {
  const output = `${noisyPrefix}\n${"  Downloaded some-crate v1.0.0\n".repeat(500)}error: something unexpected happened`;
  const failure = summarizeInstallFailure(output);
  assert.equal(failure.code, "unknown");
  assert.equal(failure.message, "error: something unexpected happened");
  assert.ok(failure.message.length <= 600);
});

test("falls back to the last meaningful lines when no error lines exist", () => {
  assert.deepEqual(extractErrorLines("npm warn foo\nfirst\nsecond"), ["first", "second"]);
});
