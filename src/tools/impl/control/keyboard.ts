import type { McpServer } from "@modelcontextprotocol/sdk/server/mcp.js";
import { registerClientTool } from "../../client-routing.js";
import { z } from "zod";
import { describeResponse, sendAndWait } from "../../factory.js";

export default function register(server: McpServer): void {
  registerClientTool(
    server,
    "keyboard",
    {
      title: "Press keys in the game",
      description:
        "Press, hold or let go keys through Roblox's own input, without the keyboard of the computer. Several keys are held together. For text use type-text-box.",
      inputSchema: z.object({
        keys: z.array(z.string()).min(1).max(6).describe("Enum.KeyCode names, such as E, Space or LeftShift."),
        action: z.enum(["press", "down", "up"]).describe("down holds the keys until up (default: press).").optional().default("press"),
        holdSeconds: z.number().min(0).max(10).describe("press: How long to hold (default: 0.08).").optional().default(0.08),
      }),
    },
    async ({ keys, action, holdSeconds }) =>
      sendAndWait({
        type: "keyboard",
        data: { keys, action, holdSeconds },
        failureMessage: (response) => "Failed to use the keyboard: " + describeResponse(response),
      })
  );
}
