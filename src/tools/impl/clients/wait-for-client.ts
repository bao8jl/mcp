import type { McpServer } from "@modelcontextprotocol/sdk/server/mcp.js";
import { z } from "zod";
import { SendArbitraryDataToClient } from "../../../bridge/handlers/shared/communication.js";
import { waitForResponse } from "../../../bridge/handlers/shared/pending-requests.js";
import { adoptNextClient, formatActiveClientListForTool, getActiveClientId, resolveTargetClient } from "../../../bridge/handlers/shared/registry.js";
import { ensureExecutor, openWithShell } from "../../../platform/executor.js";
import { describeRobloxEnd } from "../../../platform/roblox-log.js";
import { registerClientTool } from "../../client-routing.js";
import { toolTextResponse } from "../../factory.js";

export default function register(server: McpServer): void {
  registerClientTool(
    server,
    "wait-for-client",
    {
      title: "Wait until the game is connected again",
      description:
        "Wait for a client other than the one this session used last, after a place change, a rejoin or a start of the game, and continue with it. Returns at once when it is already there. With rejoin=true it first joins the place again from a Roblox that is still open but lost the connection to the game; a kick or ban is refused. With open=true it starts Roblox in placeId first, and Potassium when it is not running; never do that after a kick or ban.",
      inputSchema: z.object({
        placeId: z.number().int().positive().describe("Only accept a client in this place. Required with open.").optional(),
        open: z.boolean().describe("Start Roblox in placeId and wait for the client that connects then, in whatever place it ends up.").optional().default(false),
        rejoin: z.boolean().describe("Join the same place again from the disconnected client, for example after [Roblox shows: Lost connection].").optional().default(false),
        timeoutSeconds: z.number().min(1).max(600).describe("Longest wait (default: 90, max: 600).").optional().default(90),
      }),
    },
    async ({ placeId, open, rejoin, timeoutSeconds }) => {
      const started = Date.now();
      let done = "";
      if (rejoin) {
        const target = resolveTargetClient(getActiveClientId());
        const callId = target && SendArbitraryDataToClient("rejoin", {}, undefined, target.clientId);
        if (!callId) return toolTextResponse(`No client is connected to rejoin from; start Roblox with open=true. ${await describeRobloxEnd()}`, {}, true);
        const response = await waitForResponse(callId, 15000);
        if (response.error !== undefined && !response.clientLeft) return toolTextResponse(`Not rejoined: ${response.error}`, {}, true);
        done = `Rejoining after ${response.output ?? "a lost connection"}. `;
      } else if (open) {
        if (placeId === undefined) return toolTextResponse("open needs a placeId.", {}, true);
        done = await ensureExecutor();
        await openWithShell(`roblox://experiences/start?placeId=${placeId}`);
      }
      while (Date.now() - started < timeoutSeconds * 1000) {
        if (adoptNextClient(open || rejoin ? { connectedSince: started } : { placeId })) {
          return toolTextResponse(`${done}Connected after ${Math.round((Date.now() - started) / 1000)} s:\n${formatActiveClientListForTool()}`);
        }
        await new Promise((resolve) => setTimeout(resolve, 250));
      }
      return toolTextResponse(
        `${done}No new client within ${timeoutSeconds} s. Connected now:\n${formatActiveClientListForTool()}\n${await describeRobloxEnd()} screenshot-window shows what Roblox displays; Potassium may wait for a login.`,
        {},
        true
      );
    }
  );
}
