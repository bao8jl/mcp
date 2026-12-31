import type { McpServer } from "@modelcontextprotocol/sdk/server/mcp.js";
import { z } from "zod";
import { registerClientTool } from "../../client-routing.js";
import { describeResponse, normalizeMaxOutputChars, sendAndWait } from "../../factory.js";
import { forceSchema, maxOutputCharsSchema } from "../../schemas.js";
import { recordingShape } from "./record.js";

export default function register(server: McpServer): void {
  registerClientTool(
    server,
    "test-feature",
    {
      title: "Switch features of a script on, record what happens, switch them back",
      description:
        "For a script whose UI library is getgenv().Library with ConfigFlags and Flags: set flags, record for some seconds as record does, put every flag that changed back, and return the timeline. Replaces a running recording.",
      inputSchema: z.object({
        flags: z.record(z.string(), z.union([z.boolean(), z.number(), z.string(), z.array(z.string())]))
          .describe('Values by flag, e.g. { "Auto Farm": true, "Mobs for Auto Farm": ["Rat"] }. Options are set before toggles.'),
        seconds: z.number().min(1).max(600).describe("How long to record (default: 10).").optional().default(10),
        keep: z.boolean().describe("Leave the flags as set.").optional().default(false),
        ...recordingShape,
        filter: z.string().describe("Only lines with this text, ignoring case.").optional(),
        limit: z.number().int().min(1).max(500).describe("Most lines, the newest ones (default: 100).").optional().default(100),
        force: forceSchema,
        maxOutputChars: maxOutputCharsSchema,
      }),
    },
    async ({ code, maxOutputChars, ...options }) =>
      sendAndWait({
        type: "record",
        data: { ...options, operation: "test", source: code },
        timeoutMs: (options.seconds + 30) * 1000,
        maxOutputChars: normalizeMaxOutputChars(maxOutputChars),
        stampClient: true,
        truncationHint: "Use record with operation=read, filter, fromSeconds and toSeconds.",
        failureMessage: (response) => "Failed to test: " + describeResponse(response),
      })
  );
}
