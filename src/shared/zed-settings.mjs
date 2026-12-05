import os from "node:os";
import path from "node:path";
import { applyEdits, modify, parse, printParseErrorCode } from "jsonc-parser";

// Zed reads user settings from:
//   Windows: %APPDATA%\Zed\settings.json
//   Linux/macOS: $XDG_CONFIG_HOME/zed/settings.json (defaults to ~/.config/zed)
//   Linux Flatpak: ~/.var/app/dev.zed.Zed/config/zed/settings.json
export function zedSettingsPaths({ platform = process.platform, env = process.env, homeDir = os.homedir(), exists } = {}) {
  if (platform === "win32") {
    const appData = env.APPDATA || path.win32.join(homeDir, "AppData", "Roaming");
    return [path.win32.join(appData, "Zed", "settings.json")];
  }
  const configHome = env.XDG_CONFIG_HOME || path.posix.join(homeDir, ".config");
  const primary = path.posix.join(configHome, "zed", "settings.json");
  if (platform !== "linux") return [primary];
  const flatpakRoot = path.posix.join(homeDir, ".var", "app", "dev.zed.Zed");
  // Only touch the Flatpak sandbox config when that install actually exists.
  return exists?.(flatpakRoot) ? [primary, path.posix.join(flatpakRoot, "config", "zed", "settings.json")] : [primary];
}

// Harnesses that pick up config changes without a restart.
const LIVE_RELOAD_HARNESS_IDS = new Set(["zed"]);

// Builds the post-install hint. Zed watches settings.json and starts new
// context servers on its own, so telling users to restart it is misleading.
export function harnessReloadMessage(harnesses) {
  const restart = harnesses.filter((h) => !LIVE_RELOAD_HARNESS_IDS.has(h.id)).map((h) => h.name);
  const live = harnesses.filter((h) => LIVE_RELOAD_HARNESS_IDS.has(h.id)).map((h) => h.name);
  const parts = [];
  if (restart.length) parts.push(`Restart ${restart.join(", ")} to load the MCP server.`);
  if (live.length) parts.push(`${live.join(", ")} reloads its settings automatically; the MCP server starts on its own.`);
  return parts.join(" ");
}

export function zedContextServerEntry(serverConfig) {
  return { command: serverConfig.command, args: serverConfig.args, env: {} };
}

// Adds or replaces `context_servers.<name>` while preserving comments,
// formatting, and every other setting in the file.
export function upsertZedContextServer(source, serverName, entry) {
  const text = source.trim() ? source : "{}\n";
  const errors = [];
  const document = parse(text, errors, { allowTrailingComma: true, disallowComments: false });
  if (errors.length > 0) {
    const first = errors[0];
    throw new Error(`Zed settings contain invalid JSON (${printParseErrorCode(first.error)} at offset ${first.offset}).`);
  }
  if (!document || typeof document !== "object" || Array.isArray(document)) {
    throw new Error("Zed settings must be a JSON object.");
  }
  const formattingOptions = { insertSpaces: true, tabSize: 2, eol: text.includes("\r\n") ? "\r\n" : "\n" };
  const existing = document.context_servers;
  const edits = existing && typeof existing === "object" && !Array.isArray(existing)
    ? modify(text, ["context_servers", serverName], entry, { formattingOptions })
    : modify(text, ["context_servers"], { [serverName]: entry }, { formattingOptions });
  const updated = applyEdits(text, edits);
  return updated.endsWith("\n") ? updated : `${updated}\n`;
}
