import type { McpServer } from "@modelcontextprotocol/sdk/server/mcp.js";
import { registerClientTool } from "../../client-routing.js";
import { z } from "zod";
import { describeResponse, sendAndWait } from "../../factory.js";
import { forceSchema } from "../../schemas.js";

export default function register(server: McpServer): void {
  registerClientTool(
    server,
    "camera",
    {
      title: "Turn the camera",
      description:
        "Look at a place, for a screenshot or before a mouse click in the world. Without at, the camera goes back to the game; always do that at the end.",
      inputSchema: z.object({
        at: z.string().describe('A path of a part, model or attachment, or "x, y, z" in the world.').optional(),
        from: z.string().describe("Where the camera stands, in the same form as at. Default: beside and above it.").optional(),
        distance: z.number().min(1).max(2000).describe("Studs from at when from is not given (default: 20).").optional().default(20),
        force: forceSchema,
      }),
    },
    async ({ at, from, distance, force }) =>
      sendAndWait({
        type: "camera",
        data: { at, from, distance, force },
        failureMessage: (response) => "Failed to turn the camera: " + describeResponse(response),
      })
  );
}
