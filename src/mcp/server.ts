import { McpServer } from "@modelcontextprotocol/sdk/server/mcp.js";

import { SERVER_NAME } from "../config.js";
import { registerAllTools } from "../tools/index.js";

const INSTRUCTIONS = [
  "Roblox MCP server. Recommended workflow to keep results small and accurate:",
  "1. Call list-clients to discover clients. Pass clientId on each Roblox tool call for concurrent multi-client work; set-active-client sets only this MCP session's default. OS window tools use pid instead.",
  "2. Explore structure cheaply first: get-descendants-tree (summaryOnly) or search-instances with a tight selector and low limit; widen only when needed.",
  "3. Find code with script-grep (exact identifiers/regex); then read just the relevant range with get-script-content (use startLine/endLine).",
  "4. Use get-data-by-code only for small, targeted value probes — prefer the specialized inspection tools above, and have the returned code return compact values, never large tables. Instances are shown as their class and path.",
  "5. execute / execute-file report compile errors, early runtime errors and printed lines. Verify effects with a targeted get-data-by-code probe, and use wait-for-condition instead of polling for something to happen. To see what happens over time, or while other work goes on, use record instead of a loop that collects values.",
  "6. Keep tool outputs lean: prefer summaryOnly, filters, and low limits; only raise maxOutputChars when a single result truly needs it. Large/raw outputs degrade reasoning quality.",
  "7. For remote spying, use remote-spy with operation=list first. Start with summaryOnly=true and a low limit; narrow by name before requesting call arguments or changing block/ignore state.",
  "8. After a teleport, rejoin or crash, wait-for-client continues with the next client; with rejoin=true it returns from a lost connection while Roblox is still open, with open=true it starts Roblox. auto-load keeps a script loaded in every place of a game.",
  "9. To test a toggle of a script use test-feature. When a control tool refuses because the player is active, only observe; force needs their request.",
].join("\n");

export function createMcpServer(serverName = SERVER_NAME): McpServer {
  const server = new McpServer(
    {
      name: serverName,
      version: "2.0.0",
      description:
        "Expose MCP tools for inspecting, executing Luau in, and interacting with connected Roblox game clients. Dashboard: http://localhost:16384/.",
    },
    { instructions: INSTRUCTIONS, maxToolInputElements: 10_000 }
  );
  registerAllTools(server);
  return server;
}
