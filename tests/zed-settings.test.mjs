import assert from "node:assert/strict";
import test from "node:test";
import { parse } from "jsonc-parser";
import { harnessReloadMessage, upsertZedContextServer, zedContextServerEntry, zedSettingsPaths } from "../src/shared/zed-settings.mjs";

const entry = zedContextServerEntry({ command: "node", args: ["/opt/mcp/stdio.mjs"] });

test("resolves Zed settings path on Windows", () => {
  const paths = zedSettingsPaths({
    platform: "win32",
    env: { APPDATA: "C:\\Users\\me\\AppData\\Roaming" },
    homeDir: "C:\\Users\\me",
  });
  assert.deepEqual(paths, ["C:\\Users\\me\\AppData\\Roaming\\Zed\\settings.json"]);
});

test("resolves Zed settings path on Linux, honoring XDG_CONFIG_HOME", () => {
  assert.deepEqual(
    zedSettingsPaths({ platform: "linux", env: {}, homeDir: "/home/me", exists: () => false }),
    ["/home/me/.config/zed/settings.json"],
  );
  assert.deepEqual(
    zedSettingsPaths({ platform: "linux", env: { XDG_CONFIG_HOME: "/xdg" }, homeDir: "/home/me", exists: () => false }),
    ["/xdg/zed/settings.json"],
  );
});

test("includes the Flatpak settings path only when Flatpak Zed is installed", () => {
  const paths = zedSettingsPaths({
    platform: "linux",
    env: {},
    homeDir: "/home/me",
    exists: (p) => p === "/home/me/.var/app/dev.zed.Zed",
  });
  assert.deepEqual(paths, [
    "/home/me/.config/zed/settings.json",
    "/home/me/.var/app/dev.zed.Zed/config/zed/settings.json",
  ]);
});

test("creates context_servers in an empty settings file", () => {
  const result = upsertZedContextServer("", "roblox-executor-mcp", entry);
  assert.deepEqual(parse(result), { context_servers: { "roblox-executor-mcp": entry } });
});

test("preserves comments and other settings", () => {
  const source = `// Zed settings\n{\n  // theme comment\n  "theme": "One Dark",\n  "ui_font_size": 16,\n}\n`;
  const result = upsertZedContextServer(source, "roblox-executor-mcp", entry);
  assert.match(result, /\/\/ Zed settings/);
  assert.match(result, /\/\/ theme comment/);
  const parsed = parse(result, [], { allowTrailingComma: true });
  assert.equal(parsed.theme, "One Dark");
  assert.equal(parsed.ui_font_size, 16);
  assert.deepEqual(parsed.context_servers["roblox-executor-mcp"], entry);
});

test("replaces an existing entry and keeps other context servers", () => {
  const source = JSON.stringify({
    context_servers: {
      other: { command: "other", args: [], env: { A: "1" } },
      "roblox-executor-mcp": { command: "old", args: ["x"], env: {} },
    },
  }, null, 2);
  const parsed = parse(upsertZedContextServer(source, "roblox-executor-mcp", entry));
  assert.deepEqual(parsed.context_servers.other, { command: "other", args: [], env: { A: "1" } });
  assert.deepEqual(parsed.context_servers["roblox-executor-mcp"], entry);
});

test("throws on invalid settings instead of overwriting them", () => {
  assert.throws(() => upsertZedContextServer(`{ "theme": `, "roblox-executor-mcp", entry), /invalid JSON/);
  assert.throws(() => upsertZedContextServer(`[]`, "roblox-executor-mcp", entry), /JSON object/);
});

test("does not tell users to restart Zed", () => {
  assert.equal(
    harnessReloadMessage([{ id: "zed", name: "Zed" }]),
    "Zed reloads its settings automatically; the MCP server starts on its own.",
  );
  assert.equal(
    harnessReloadMessage([{ id: "cursor", name: "Cursor" }, { id: "zed", name: "Zed" }]),
    "Restart Cursor to load the MCP server. Zed reloads its settings automatically; the MCP server starts on its own.",
  );
});

test("keeps CRLF line endings", () => {
  const source = `{\r\n  "theme": "One Dark"\r\n}\r\n`;
  const result = upsertZedContextServer(source, "roblox-executor-mcp", entry);
  assert.ok(!/[^\r]\n/.test(result), "found a bare LF");
  assert.deepEqual(parse(result).context_servers["roblox-executor-mcp"], entry);
});
