import type { McpServer } from "@modelcontextprotocol/sdk/server/mcp.js";
import { registerClientTool } from "../../client-routing.js";
import { SendArbitraryDataToClient } from "../../../bridge/handlers/shared/communication.js";
import { waitForResponse } from "../../../bridge/handlers/shared/pending-requests.js";
import { formatActiveClientListForTool, getActiveClients } from "../../../bridge/handlers/shared/registry.js";
import { describeRobloxEnd } from "../../../platform/roblox-log.js";

const ACTIVITY_TIMEOUT_MS = 1500;

/** When someone last used the mouse or keyboard in a game; empty when it does not answer. */
async function activityNote(clientId: string): Promise<string> {
  const callId = SendArbitraryDataToClient("activity", {}, undefined, clientId);
  const response = callId === null ? undefined : await waitForResponse(callId, ACTIVITY_TIMEOUT_MS);
  if (response?.output === undefined) return "";
  return response.output === "none" ? " no input by the player seen" : ` player active ${response.output} s ago`;
}

export default function register(server: McpServer): void {
  registerClientTool(
    server,
    "list-clients",
    {
      title: "List connected Roblox clients",
      description:
        "List connected Roblox game clients with clientId, session metadata, and how long ago the player used the mouse or keyboard in the game. Without a client it says how Roblox ended. Use before set-active-client when multiple clients are connected or the target client is unknown.",
    },
    async () => {
      const clients = getActiveClients();
      const notes = new Map(await Promise.all(clients.map(async ({ clientId }) => [clientId, await activityNote(clientId)] as const)));
      const text = formatActiveClientListForTool(undefined, notes) + (clients.length === 0 ? ` ${await describeRobloxEnd()}` : "");
      return { content: [{ type: "text" as const, text }] };
    }
  );
}
