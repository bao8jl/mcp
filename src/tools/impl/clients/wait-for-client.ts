import type { McpServer } from "@modelcontextprotocol/sdk/server/mcp.js";
import { z } from "zod";
import { adoptNextClient, formatActiveClientListForTool } from "../../../bridge/handlers/shared/registry.js";
import { ensureExecutor, openWithShell } from "../../../platform/executor.js";
import { registerClientTool } from "../../client-routing.js";
import { toolTextResponse } from "../../factory.js";

export default function register(server: McpServer): void {
  registerClientTool(
    server,
    "wait-for-client",
    {
      title: "Wait until the game is connected again",
      description:
        "Wait for a client other than the one this session used last, after a place change, a rejoin or a start of the game, and continue with it. Returns at once when it is already there. With open=true it starts Roblox in placeId first, and Potassium when it is not running; never do that after a kick or ban.",
      inputSchema: z.object({
        placeId: z.number().int().positive().describe("Only accept a client in this place. Required with open.").optional(),
        open: z.boolean().describe("Start Roblox in placeId and wait for the client that connects then, in whatever place it ends up.").optional().default(false),
        timeoutSeconds: z.number().min(1).max(110).describe("Longest wait (default: 90, max: 110).").optional().default(90),
      }),
    },
    async ({ placeId, open, timeoutSeconds }) => {
      const started = Date.now();
      let executor = "";
      if (open) {
        if (placeId === undefined) return toolTextResponse("open needs a placeId.", {}, true);
        executor = await ensureExecutor();
        await openWithShell(`roblox://experiences/start?placeId=${placeId}`);
      }
      while (Date.now() - started < timeoutSeconds * 1000) {
        if (adoptNextClient(open ? { connectedSince: started } : { placeId })) {
          return toolTextResponse(`${executor}Connected after ${Math.round((Date.now() - started) / 1000)} s:\n${formatActiveClientListForTool()}`);
        }
        await new Promise((resolve) => setTimeout(resolve, 250));
      }
      return toolTextResponse(
        `${executor}No new client within ${timeoutSeconds} s. Connected now:\n${formatActiveClientListForTool()}\nscreenshot-window shows what Roblox displays; Potassium may wait for a login.`,
        {},
        true
      );
    }
  );
}
