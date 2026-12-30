import fsSync from "node:fs";
import { createRequire } from "node:module";
import path from "node:path";
import os from "node:os";

export function resolveTypeScriptCompiler(serverRoot) {
  return createRequire(path.join(serverRoot, "package.json")).resolve("typescript/bin/tsc");
}

export function resolveCargoCommand({ env = process.env, homeDir = os.homedir(), platform = process.platform } = {}) {
  const pathKey = Object.keys(env).find((key) => key.toLowerCase() === "path") || "PATH";
  const delimiter = platform === "win32" ? ";" : ":";
  const directories = [
    ...(env[pathKey] || "").split(delimiter).filter(Boolean),
    path.join(env.CARGO_HOME || path.join(homeDir, ".cargo"), "bin"),
  ];
  const executable = platform === "win32" ? "cargo.exe" : "cargo";
  const command = directories.map((directory) => path.join(directory, executable)).find((candidate) => {
    try {
      if (!fsSync.statSync(candidate).isFile()) return false;
      fsSync.accessSync(candidate, platform === "win32" ? fsSync.constants.F_OK : fsSync.constants.X_OK);
      return true;
    } catch { return false; }
  });
  if (!command) throw new Error("Rust and Cargo were not found. Install Rust with rustup, then retry.");
  return { command, env: { ...env, [pathKey]: [...new Set(directories)].join(delimiter) } };
}
