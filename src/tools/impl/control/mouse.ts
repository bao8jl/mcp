import type { McpServer } from "@modelcontextprotocol/sdk/server/mcp.js";
import { registerClientTool } from "../../client-routing.js";
import { z } from "zod";
import { describeResponse, sendAndWait } from "../../factory.js";
import { forceSchema } from "../../schemas.js";

export default function register(server: McpServer): void {
  registerClientTool(
    server,
    "mouse",
    {
      title: "Use the mouse in the game",
      description:
        "Click, hold, drag, move or scroll through Roblox's own input, as a player would, without the mouse of the computer. It says when another object lies on top. Down holds until up.",
      inputSchema: z.object({
        action: z.enum(["click", "down", "up", "move", "drag", "scroll"]),
        at: z
          .string()
          .describe('A path of a GUI object, or of a part or model in view, or "x, y" in pixels of the game view, top bar included.'),
        to: z.string().describe("drag: Where to let go, in the same form as at.").optional(),
        right: z.boolean().describe("Use the right button.").optional(),
        holdSeconds: z.number().min(0).max(10).describe("click: How long to hold; drag: how long it takes, at least 0.3 (default: 0.08).").optional().default(0.08),
        amount: z.number().int().min(-50).max(50).describe("scroll: Steps, up when positive and down when negative (default: 3).").optional().default(3),
        force: forceSchema,
      }),
    },
    async ({ action, at, to, right, holdSeconds, amount, force }) =>
      sendAndWait({
        type: "mouse",
        data: { action, at, to, right, holdSeconds, amount, force },
        failureMessage: (response) => "Failed to use the mouse: " + describeResponse(response),
      })
  );
}
