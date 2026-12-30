import type { McpServer } from "@modelcontextprotocol/sdk/server/mcp.js";
import { registerClientTool } from "../../client-routing.js";
import { z } from "zod";
import { describeResponse, sendAndWait } from "../../factory.js";
import { maxOutputCharsSchema } from "../../schemas.js";

export default function register(server: McpServer): void {
  registerClientTool(
    server,
    "get-console-output",
    {
      title: "Get the console output of the Roblox Game Client",
      description:
        "Read the console of the active client: the log history of the game, and what code run through this server printed. Equal lines are shown once with a count and the age of the newest.",
      inputSchema: z.object({
        limit: z
          .number()
          .describe("Maximum number of different lines to return (default: 10, max: 200)")
          .optional()
          .default(10),
        level: z
          .enum(["Output", "Info", "Warning", "Error"])
          .describe("Only lines of this level.")
          .optional(),
        sinceSeconds: z
          .number()
          .positive()
          .describe("Only lines of the last seconds, for example since the last execute.")
          .optional(),
        logsOrder: z
          .enum(["NewestFirst", "OldestFirst"])
          .describe("The order of the logs to return (default: NewestFirst)")
          .optional()
          .default("NewestFirst"),
        filter: z
          .string()
          .describe("Only lines that contain this text, in upper or lower case")
          .optional(),
        summaryOnly: z
          .boolean()
          .describe("When true, return log counts by level instead of individual log lines.")
          .optional()
          .default(false),
        maxOutputChars: maxOutputCharsSchema,
      }),
    },
    async ({ limit, level, sinceSeconds, logsOrder, filter, summaryOnly, maxOutputChars }) =>
      sendAndWait({
        type: "get-console-output",
        data: { limit, level, sinceSeconds, logsOrder, filter, summaryOnly },
        maxOutputChars,
        stampClient: true,
        truncationHint: "Rerun get-console-output with a filter, level, sinceSeconds or lower limit.",
        failureMessage: (response) => "Failed to get console output: " + describeResponse(response),
      })
  );
}
