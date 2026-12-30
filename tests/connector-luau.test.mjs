import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import test from "node:test";
import { fileURLToPath } from "node:url";

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..");
const run = (tool, ...args) => spawnSync(tool, args, { cwd: root, encoding: "utf8" });
const missing = ["darklua", "luau"].filter((tool) => run(tool, "--help").error);
const shim = fs.readFileSync(path.join(root, "tests", "fixtures", "roblox-shim.luau"), "utf8");

for (const file of fs.readdirSync(path.join(root, "tests")).filter((name) => name.endsWith(".test.luau"))) {
  // Modules see no globals of the test, so everything becomes one file with the shim on top.
  test(file, { skip: missing.length > 0 && `needs ${missing.join(" and ")} on PATH` }, (t) => {
    const directory = fs.mkdtempSync(path.join(os.tmpdir(), "roblox-mcp-luau-"));
    t.after(() => fs.rmSync(directory, { recursive: true, force: true }));
    const bundle = path.join(directory, "bundle.luau");
    const joined = run("darklua", "process", "--config", ".darklua.json", `tests/${file}`, bundle);
    assert.equal(joined.status, 0, joined.stderr);
    fs.writeFileSync(bundle, shim + fs.readFileSync(bundle, "utf8"));
    const result = run("luau", bundle);
    assert.equal(result.status, 0, result.stdout + result.stderr);
    assert.doesNotMatch(result.stdout, /thread error/);
  });
}
