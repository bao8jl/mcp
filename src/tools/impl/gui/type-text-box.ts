import type { McpServer } from "@modelcontextprotocol/sdk/server/mcp.js";
import { registerClientTool } from "../../client-routing.js";
import { z } from "zod";
import { describeResponse, sendAndWait } from "../../factory.js";
import { instancePathSchema } from "../../schemas.js";

export default function register(server: McpServer): void {
  registerClientTool(
    server,
    "type-text-box",
    {
      title: "Type into a TextBox",
      description:
        "Put text into a Roblox TextBox, then leave the box, so the game sees it as entered.",
      inputSchema: z.object({
        path: instancePathSchema,
        text: z.string().describe("The text for the TextBox"),
        enter: z
          .boolean()
          .describe("Whether to press Enter after typing")
          .optional()
          .default(false),
        useKeyPress: z
          .boolean()
          .describe(
            "Type letter by letter behind the text that is there, instead of replacing the text. Only needed when the game reacts to single letters."
          )
          .optional()
          .default(false),
      }),
    },
    async ({ path, text, enter, useKeyPress }) =>
      sendAndWait({
        type: "type-text-box",
        data: { path, text, enter, useKeyPress },
        failureMessage: (response) =>
          "Failed to type into TextBox: " + describeResponse(response),
      })
  );
}
