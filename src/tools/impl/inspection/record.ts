import type { McpServer } from "@modelcontextprotocol/sdk/server/mcp.js";
import { z } from "zod";
import { registerClientTool } from "../../client-routing.js";
import { describeResponse, normalizeMaxOutputChars, sendAndWait } from "../../factory.js";
import { maxOutputCharsSchema, threadContextSchema } from "../../schemas.js";

/** What a recording can watch, the same for record and test-feature. */
export const recordingShape = {
  code: z.string().describe("Luau that returns a table of named values to watch, e.g. `return { Health = Humanoid.Health, Spot = Root.Position }`, or a function that returns it, so that lookups and require run only once. It runs on every check, so only read state in it.").optional(),
  remotes: z.string().describe("Also record remote calls whose path contains this text; an empty text records all. Loads the remote spy, which hooks the game.").optional(),
  trace: z.string().describe("Luau that returns a table of named functions, e.g. `return { Fire = require(Weapon).Fire }`. Each call is recorded with its arguments and the script and line it came from. Hooks these functions until the recording ends.").optional(),
  ignore: z.string().describe("Leave out screen texts with this text in them or in the name of their screen.").optional(),
  intervalSeconds: z.number().min(0.05).max(30).describe("Time between checks (default: 0.2).").optional().default(0.2),
  threadContext: threadContextSchema,
};

export default function register(server: McpServer): void {
  registerClientTool(
    server,
    "record",
    {
      title: "Record what happens in the game over time",
      description:
        "Record in the background of the active Roblox client while other work goes on, and read it as one timeline of changes. start returns at once and replaces an earlier recording; read shows it at any time; stop ends it and shows it. Always recorded: errors of the game, lines printed by executed code, texts that appear on the screen, and the message Roblox shows after a kick or lost connection. Optional: values from code, remote calls, and calls of functions. It ends after an hour or with the place; read in the next place still shows the last 300 lines of it. code, remotes, trace, ignore and intervalSeconds are for start. Countdowns and names over heads are left out.",
      inputSchema: z.object({
        operation: z.enum(["start", "read", "stop"]),
        ...recordingShape,
        fromSeconds: z.number().min(0).describe("read, stop: Only what happened from this second of the recording on.").optional(),
        toSeconds: z.number().min(0).describe("read, stop: Only what happened up to this second.").optional(),
        filter: z.string().describe("read, stop: Only lines with this text, ignoring case.").optional(),
        limit: z.number().int().min(1).max(500).describe("read, stop: Most lines, the newest ones (default: 100).").optional().default(100),
        maxOutputChars: maxOutputCharsSchema,
      }),
    },
    async ({ code, maxOutputChars, ...options }) =>
      sendAndWait({
        type: "record",
        data: { ...options, source: code },
        timeoutMs: 20000,
        maxOutputChars: normalizeMaxOutputChars(maxOutputChars),
        stampClient: true,
        truncationHint: "Read again with filter, fromSeconds and toSeconds, or a lower limit.",
        failureMessage: (response) => "Failed to record: " + describeResponse(response),
      })
  );
}
