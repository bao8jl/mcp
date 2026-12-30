import type { McpServer } from "@modelcontextprotocol/sdk/server/mcp.js";
import { registerClientTool } from "../../client-routing.js";
import { z } from "zod";
import { describeResponse, sendAndWait } from "../../factory.js";

export default function register(server: McpServer): void {
  registerClientTool(
    server,
    "move-character",
    {
      title: "Move the character",
      description:
        "Walk the character to a place around obstacles, or teleport it there, and report where it is afterwards. A distance left after a teleport means that the game pulled it back.",
      inputSchema: z.object({
        to: z.string().describe('A path of a part, model or attachment, or "x, y, z" in the world.'),
        how: z.enum(["walk", "teleport"]).describe("Default: walk.").optional().default("walk"),
        timeoutSeconds: z.number().min(1).max(100).describe("walk: Longest time (default: 30).").optional().default(30),
      }),
    },
    async ({ to, how, timeoutSeconds }) =>
      sendAndWait({
        type: "move-character",
        data: { to, how, timeoutSeconds },
        timeoutMs: (timeoutSeconds + 10) * 1000,
        failureMessage: (response) => "Failed to move the character: " + describeResponse(response),
      })
  );
}
