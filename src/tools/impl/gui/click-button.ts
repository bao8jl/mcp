import type { McpServer } from "@modelcontextprotocol/sdk/server/mcp.js";
import { registerClientTool } from "../../client-routing.js";
import { z } from "zod";
import { describeResponse, sendAndWait } from "../../factory.js";
import { instancePathSchema } from "../../schemas.js";

export default function register(server: McpServer): void {
  registerClientTool(
    server,
    "click-button",
    {
      title: "Click a GuiButton",
      description:
        "Left-click a Roblox TextButton or ImageButton by firing its GUI signals, and report how many listeners each signal has.",
      inputSchema: z.object({
        path: instancePathSchema,
        action: z
          .enum(["Activated", "MouseButton1Down", "MouseButton1Up", "MouseButton1Click", "MouseButton2Down", "MouseButton2Up", "MouseButton2Click"])
          .describe("Fire only this signal instead of a whole left click.")
          .optional(),
      }),
    },
    async ({ path, action }) =>
      sendAndWait({
        type: "click-button",
        data: { path, action },
        failureMessage: (response) =>
          "Failed to click Button: " + describeResponse(response),
      })
  );
}
