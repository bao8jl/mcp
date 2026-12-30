#!/usr/bin/env node

import { spawnSync } from "node:child_process";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { clearAdapter, resolveTypeScriptCompiler, resolveCargoCommand } from "./package-command.mjs";

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..");
const defaultDist = path.join(root, "dist");
const outputDir = path.resolve(process.env.ROBLOX_MCP_DIST_DIR || defaultDist);

if (outputDir === root || !outputDir.startsWith(`${root}${path.sep}`)) {
  throw new Error(`Refusing to build outside the repository: ${outputDir}`);
}

let tscEntry;
try {
  tscEntry = resolveTypeScriptCompiler(root);
} catch (error) {
  if (error.code !== "MODULE_NOT_FOUND") throw error;
  console.error("TypeScript is missing. Run npm install --include=dev --ignore-scripts, then retry the build.");
  process.exit(1);
}
const adapterName = process.platform === "win32" ? "roblox-mcp-adapter.exe" : "roblox-mcp-adapter";
const reuseAdapter = process.argv.includes("--reuse-adapter");
if (reuseAdapter && !fs.existsSync(path.join(root, "adapter", "target", "release", adapterName))) {
  console.error("--reuse-adapter needs an adapter that was built before.");
  process.exit(1);
}
let cargo;
try {
  if (!reuseAdapter) cargo = resolveCargoCommand();
} catch (error) {
  console.error(error.message);
  process.exit(1);
}
const native = reuseAdapter ? { status: 0 } : spawnSync(cargo.command, ["build", "--release", "--locked", "--manifest-path", path.join(root, "adapter", "Cargo.toml")],
  { cwd: root, env: cargo.env, stdio: "inherit" });
if (native.error) console.error(`Rust toolchain required: ${native.error.message}`);
if (native.status !== 0) process.exit(native.status || 1);

clearAdapter(path.join(outputDir, adapterName), path.join(root, "adapter", "target"));
fs.rmSync(outputDir, { recursive: true, force: true });
const compile = spawnSync(
  process.execPath,
  [tscEntry, "--outDir", outputDir],
  { cwd: root, env: process.env, stdio: "inherit" }
);
if (compile.status !== 0) process.exit(compile.status || 1);

fs.copyFileSync(path.join(root, "adapter", "target", "release", adapterName), path.join(outputDir, adapterName));
fs.chmodSync(path.join(outputDir, adapterName), 0o755);

for (const extension of [".js", ".d.ts"]) {
  const indexEntry = path.join(outputDir, `index${extension}`);
  if (fs.existsSync(indexEntry)) {
    fs.renameSync(indexEntry, path.join(outputDir, `adapter${extension}`));
  }
}
fs.copyFileSync(
  path.join(root, "scripts", "adapter-bootstrap.mjs"),
  path.join(outputDir, "index.js")
);
fs.copyFileSync(
  path.join(root, "scripts", "core-bootstrap.mjs"),
  path.join(outputDir, "core-bootstrap.js")
);

const copy = spawnSync(
  process.execPath,
  [path.join(root, "scripts", "copy-assets.mjs")],
  {
    cwd: root,
    env: { ...process.env, ROBLOX_MCP_DIST_DIR: outputDir },
    stdio: "inherit",
  }
);
if (copy.status !== 0) process.exit(copy.status || 1);
