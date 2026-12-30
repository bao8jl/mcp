# Roblox Executor MCP

Personal fork of [upio/roblox-executor-mcp](https://gitlab.com/upio/roblox-executor-mcp) (MIT), cut down to Windows and Claude Code. It lets an agent run code in a Roblox client, read its state, search its scripts, watch remotes and take screenshots. Dashboard: `http://localhost:16384/`.

## Changes in this fork

- Only this computer can use the server. Requests from other devices and from pages of other sites are refused; set the environment variable `ROBLOX_MCP_ALLOW_REMOTE=1` on the core to allow other devices.
- `execute` and `execute-file` report compile errors, and the runtime errors and printed lines of the first seconds (`waitSeconds`). Code is sent as it is written, so directives such as `--!native` and line numbers stay right.
- `wait-for-condition` waits in the game until a condition is true instead of being polled.
- `wait-for-client` waits for the game after a teleport, rejoin or crash, and can start Roblox in a place.
- A session keeps following the same account when it changes the place. Calls end at once when the client leaves, and errors say who is connected or who left last.
- Values are written exactly: whole numbers, valid text, instances as class and path. Nothing is downloaded for that, so the connector also starts when GitHub is not reachable.
- Every tool takes the paths that the other tools show, also with dots, spaces and equal names in them.
- `get-console-output` includes what code run through the server printed, shows equal lines once, and filters by level and age.
- A message on the screen of the game, such as a kick or a lost connection, is shown with every result.
- `remote-spy` lists the busiest remotes first and shows the values a remote function returned.
- `type-text-box` types into the box and nowhere else; `click-button` is a left click and says whether a script listens.
- Scripts are decompiled on the first search instead of on every join, and sources that only mention a decompiler error are no longer dropped.
- Loading the connector again replaces the running one, see [advanced](docs/advanced.md#connector-options).
- The core starts in a quarter of a second instead of more than one. Screenshots no longer block other calls.
- When the core was stopped or updated, the next call starts it, waits for the game and goes through. A call that may have run already is never sent twice. Open chats then ask for the tools again, so they see new ones without a restart.
- `npm run build` needs no Rust when the adapter was built before, and a build works while chats are open.

Removed: updater, relay between several servers, installers and guides for other clients, setup for other devices in the dashboard, Linux screenshots, semantic search as a tool, research files.

To take over changes of the original project: `git fetch upstream`, then merge or pick commits of `upstream/main` and build again.

## Setup

Needs Node.js 24 and an executor with `loadstring`, `request` and preferably `WebSocket`.

```bash
npm ci --ignore-scripts
npm run build          # reuses adapter/target/release/roblox-mcp-adapter.exe
npm run build:adapter  # builds that file; needs Rust
```

`npm run build:connector` joins `connector-src/` into `connector.luau`; needs darklua. The tests of the connector also need the `luau` command; without the two they are skipped.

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
