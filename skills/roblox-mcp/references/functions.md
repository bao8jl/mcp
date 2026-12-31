# Function guide

Always prefer the live MCP schemas over this summary.

## Read-path priority

Choose the first tool that can answer the question:

1. A specialized inspection tool.
2. `get-data-by-code` for a small custom read that must return values.
3. `execute` or `execute-file` for an intentional side effect.

## Client routing

- `list-clients`: List connected Roblox clients, their IDs and when the player last touched the controls. Without a client it says how Roblox ended.
- `set-active-client`: Route later calls to one client.
- `wait-for-client`: Wait for the game after a teleport, rejoin or crash, or start it in a place with `open=true`, which also starts Potassium when it is not running. With `rejoin=true` it joins the place again from a Roblox that is open but disconnected.

## Inspection and search

- `get-game-info`: Read place and universe metadata.
- `get-descendants-tree`: Summarize or inspect hierarchy below a root.
- `search-instances`: Find instances with `QueryDescendants` selectors. Prefer this over retrieving descendants and filtering them afterward.
- `inspect-instance`: Show the changed properties, attributes and tags of one instance; `filter` for one property.
- `script-grep`: Search decompiled scripts by exact text or regex.
- `get-script-content`: Read one script or a focused source range.
- `get-console-output`: Read the console of the game and what executed code printed; narrow it with `level`, `sinceSeconds` and `filter`.
- `record`: Record in the background and read one timeline of changed values, remote calls, errors, prints and texts on the screen. `start`, then `read` at any time, then `stop`. `trace` shows who calls a function; `ignore` leaves out noisy texts. In the next place `read` still shows the last recording.
- `test-feature`: Set flags of a script with `getgenv().Library`, record for some seconds and put them back.
- `get-data-by-code`: Run a small Luau probe and return serialized raw values. The code must `return` its result.

## Execution and interaction

- `execute`: Run Luau for an intentional side effect; it reports compile errors, early runtime errors and printed lines, not values.
- `wait-for-condition`: Wait until a read-only check becomes true instead of polling.
- `execute-file`: Run a local `.luau` or `.lua` file for an intentional side effect.
- `auto-load`: Run a file by itself in every place of a game from now on, until it is removed. It does not run in the open place, so use `execute-file` there.
- `click-button`: Left-click a Roblox `GuiButton`. With no listener nothing reacts, so use `mouse` or look for another button.
- `type-text-box`: Put text into a Roblox `TextBox`.
- `mouse`: Click, hold, drag, move or scroll at a GUI object, a part in view or `x, y`.
- `keyboard`: Press keys together, or hold them with `down` until `up`.
- `move-character`: Walk, hold the movement keys or teleport to a place; it tells how far the character ended from it.
- `interact`: Use a ProximityPrompt, ClickDetector or touch part.
- `camera`: Look at a place. Call it without `at` afterwards to give the camera back.

## Remote inspection

- `remote-spy`: List, inspect, block, unblock, ignore, or unignore captured remotes.

## Windows host tools

- `list-roblox-windows`: List visible Roblox windows and PIDs on Windows.
- `screenshot-window`: Capture a selected Roblox OS window on Windows.

## Selection rules

- Known name, string, remote, or API: use `script-grep`.
- Known instance criteria: use `search-instances`.
- Unknown hierarchy: start with `get-descendants-tree` summary mode.
- Need to know when and in which order things happened, or a test runs longer than a call: use `record`, not a loop that collects values.
- Need a custom read or returned values: use `get-data-by-code`, not `execute`.
- Need an intentional side effect with no returned data: use `execute` or `execute-file`, then verify.
- Need to act as a player: use `mouse`, `keyboard`, `move-character`, `interact` and `camera`, not desktop control, which takes the mouse away from the user.
- Need to find GC functions or tables: use `get-data-by-code` with `filtergc`.
- Need a custom selector-expressible instance query: use `QueryDescendants` inside `get-data-by-code`.

See [runtime-patterns.md](runtime-patterns.md) for exact code patterns and fallback conditions.
