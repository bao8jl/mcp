import type { McpServer } from "@modelcontextprotocol/sdk/server/mcp.js";
import { registerClientTool } from "../../client-routing.js";
import { z } from "zod";
import { describeResponse, sendAndWait } from "../../factory.js";
import { instancePathSchema } from "../../schemas.js";

export default function register(server: McpServer): void {
  registerClientTool(
    server,
    "interact",
    {
      title: "Use an object in the world",
      description:
        "Use the first ProximityPrompt, ClickDetector or touch part in an instance through the executor. The server may still check the distance, so move the character there first.",
      inputSchema: z.object({
        path: instancePathSchema,
      }),
    },
    async ({ path }) =>
      sendAndWait({
        type: "interact",
        data: { path },
        failureMessage: (response) => "Failed to interact: " + describeResponse(response),
      })
  );
}
