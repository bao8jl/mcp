import type { McpServer } from "@modelcontextprotocol/sdk/server/mcp.js";
import { registerClientTool } from "../../client-routing.js";
import { z } from "zod";
import { describeResponse, sendAndWait } from "../../factory.js";
import { instancePathSchema } from "../../schemas.js";

export default function register(server: McpServer): void {
  registerClientTool(
    server,
    "inspect-instance",
    {
      title: "Inspect one instance",
      description:
        "Show the properties of an instance that differ from a new one, with its attributes and tags.",
      inputSchema: z.object({
        path: instancePathSchema,
        filter: z.string().min(1).describe("Only properties and attributes with this text in their name, also unchanged ones.").optional(),
        all: z.boolean().describe("Also show unchanged properties.").optional(),
      }),
    },
    async ({ path, filter, all }) =>
      sendAndWait({
        type: "inspect-instance",
        data: { path, filter, all },
        failureMessage: (response) => "Failed to inspect the instance: " + describeResponse(response),
      })
  );
}
