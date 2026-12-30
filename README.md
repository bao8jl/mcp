# Roblox Executor MCP

Personal fork of [upio/roblox-executor-mcp](https://gitlab.com/upio/roblox-executor-mcp) (MIT), cut down to Windows and Claude Code. It lets an agent run code in a Roblox client, read its state, search its scripts, watch remotes and take screenshots. Dashboard: `http://localhost:16384/`.

## Changes in this fork

- Only this computer can use the server. Requests from other devices and from pages of other sites are refused; set the environment variable `ROBLOX_MCP_ALLOW_REMOTE=1` on the core to allow other devices.
- `execute` and `execute-file` report compile errors and runtime errors raised in the first seconds (`waitSeconds`).
- `wait-for-condition` waits in the game until a condition is true instead of being polled.
- Scripts are decompiled on the first search instead of on every join.
- `get-data-by-code` returns strings up to `maxOutputChars` and 200 entries per table instead of 500 characters and 60 entries.
- Screenshots on Windows no longer block other calls.
- `node scripts/build-server.mjs --reuse-adapter` builds without Rust when the adapter was built before.

Removed: updater, installers and guides for other clients, setup for other devices in the dashboard, Linux screenshots, semantic search as a tool, research files.

To take over changes of the original project: `git fetch upstream`, then merge or pick commits of `upstream/main` and build again.

## Setup

Needs Node.js 24 and an executor with `loadstring`, `request` and preferably `WebSocket`.

```bash
npm ci --ignore-scripts
npm run build          # reuses adapter/target/release/roblox-mcp-adapter.exe
npm run build:adapter  # builds that file; needs Rust
```

`npm run build:connector` joins `connector-src/` into `connector.luau`; needs darklua.

- Claude Code: see [setup](docs/setup-claude-code.md). The command is `dist/roblox-mcp-adapter.exe --server-name roblox-mcp`.
- Executor, in Auto Execute:

```lua
while not getgenv().MCP_Loaded do
    local bridgeUrl = getgenv().BridgeURL or "localhost:16384"
    pcall(function() loadstring(game:HttpGet("http://" .. bridgeUrl .. "/script.luau"))() end)

    task.wait(0.15)
end
```

More options: [advanced](docs/advanced.md).

## Security

The server runs any code it is given in the game. It accepts only this computer; with `ROBLOX_MCP_ALLOW_REMOTE=1` every device that reaches port `16384` can use it, so never expose that port to the internet.

## License

[MIT](LICENSE)
