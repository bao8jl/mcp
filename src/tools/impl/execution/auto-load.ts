import fs from "node:fs";
import path from "node:path";
import type { McpServer } from "@modelcontextprotocol/sdk/server/mcp.js";
import { z } from "zod";
import { describeAutoLoad, setAutoLoad } from "../../../bridge/auto-load.js";
import { getActiveClientId, resolveTargetClient } from "../../../bridge/handlers/shared/registry.js";
import { registerClientTool } from "../../client-routing.js";
import { toolTextResponse } from "../../factory.js";

export default function register(server: McpServer): void {
  registerClientTool(
    server,
    "auto-load",
    {
      title: "Load a script in every place of a game by itself",
      description:
        "Set a local script that runs by itself each time a client enters any place of a game, also after Roblox was closed and started again. The file is read anew each time. It does not run in the place that is open now, and stays set until it is removed. list shows what is set and how the last load went.",
      inputSchema: z.object({
        operation: z.enum(["set", "list", "remove"]),
        filePath: z.string().describe("set: The absolute path of the .luau or .lua file.").optional(),
        setupCode: z.string().describe("set: Luau that runs after the script, for example to load a config.").optional(),
        gameId: z.number().int().positive().describe("set, remove: game.GameId, not a PlaceId (default: the game of the client).").optional(),
      }),
    },
    async ({ operation, filePath, setupCode, gameId }) => {
      if (operation === "list") return toolTextResponse(describeAutoLoad());
      const wanted = gameId ?? resolveTargetClient(getActiveClientId())?.gameId;
      if (!wanted) return toolTextResponse("No client tells its game, so pass gameId.", {}, true);
      if (operation === "remove") {
        await setAutoLoad(wanted);
        return toolTextResponse(`Removed.\n${describeAutoLoad()}`);
      }
      if (!filePath || !path.isAbsolute(filePath) || !fs.existsSync(filePath)) {
        return toolTextResponse(`File not found: ${filePath ?? "filePath is missing"}. It needs an absolute path.`, {}, true);
      }
      await setAutoLoad(wanted, { gameId: wanted, filePath, setupCode });
      return toolTextResponse(`Set from the next place on.\n${describeAutoLoad()}`);
    }
  );
}
