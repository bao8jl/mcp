# Zed Setup

`npm run install:harnesses` (or `npm run install:harnesses:cli`) can configure Zed for you. Use this guide to set it up manually.

## 1. Open Zed settings

In Zed, open the command palette (`Ctrl+Shift+P` / `Cmd+Shift+P`) and run **"zed: open settings file"**, or edit the file directly:

- **Windows:** `%APPDATA%\Zed\settings.json`
- **Linux:** `~/.config/zed/settings.json` (or `$XDG_CONFIG_HOME/zed/settings.json`)
- **Linux (Flatpak):** `~/.var/app/dev.zed.Zed/config/zed/settings.json`
- **macOS:** `~/.config/zed/settings.json`

## 2. Add the MCP server

Merge a `context_servers` entry into your existing settings. Zed's settings file allows comments and trailing commas, so keep whatever is already there:

```jsonc
{
  "context_servers": {
    "roblox-mcp": {
      "command": "/path/to/roblox-executor-mcp/dist/roblox-mcp-adapter",
      "args": ["--server-name", "roblox-mcp"],
      "env": {}
    }
  }
}
```

**Windows example:**

```jsonc
{
  "context_servers": {
    "roblox-mcp": {
      "command": "C:\\Users\\YourName\\roblox-executor-mcp\\dist\\roblox-mcp-adapter.exe",
      "args": ["--server-name", "roblox-mcp"],
      "env": {}
    }
  }
}
```

Replace the path with the actual location where you cloned the repo.

## 3. Reload

Zed reloads `settings.json` automatically when you save it. You don't need to restart.

## Verify

Open the Agent Panel settings (**agent: open settings**). `roblox-mcp` should appear under **Model Context Protocol (MCP) Servers** with a green status dot. If the server isn't connecting:

- Make sure you ran `pnpm install && pnpm run build` first
- Check that the path to `dist/roblox-mcp-adapter` is correct
- Open the server's log from the Agent Panel settings, or run **zed: open log**, to see startup errors
