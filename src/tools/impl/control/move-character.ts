import type { McpServer } from "@modelcontextprotocol/sdk/server/mcp.js";
import { registerClientTool } from "../../client-routing.js";
import { z } from "zod";
import { describeResponse, sendAndWait } from "../../factory.js";
import { forceSchema } from "../../schemas.js";

export default function register(server: McpServer): void {
  registerClientTool(
    server,
    "move-character",
    {
      title: "Move the character",
      description:
        "Walk the character to a place around obstacles, or teleport it there, and report where it is afterwards. keys holds the movement keys, for games that move the character with a script of their own; walk changes to it by itself when the character does not take a step. A distance left after a teleport means that the game pulled it back.",
      inputSchema: z.object({
        to: z.string().describe('A path of a part, model or attachment, or "x, y, z" in the world.'),
        how: z.enum(["walk", "keys", "teleport"]).describe("Default: walk.").optional().default("walk"),
        timeoutSeconds: z.number().min(1).max(100).describe("walk, keys: Longest time (default: 30).").optional().default(30),
        force: forceSchema,
      }),
    },
    async ({ to, how, timeoutSeconds, force }) =>
      sendAndWait({
        type: "move-character",
        data: { to, how, timeoutSeconds, force },
        timeoutMs: (timeoutSeconds + 10) * 1000,
        failureMessage: (response) => "Failed to move the character: " + describeResponse(response),
      })
  );
}
