import type { McpServer } from "@modelcontextprotocol/sdk/server/mcp.js";
import { z } from "zod";
import { registerClientTool } from "../../client-routing.js";
import { describeResponse, normalizeMaxOutputChars, sendAndWait, sourceWithThreadContext } from "../../factory.js";
import { maxOutputCharsSchema, threadContextSchema } from "../../schemas.js";

export function conditionSource(code: string, timeoutSeconds: number, intervalSeconds: number): string {
  return `local __check = function() ${code}
end
local __start = os.clock()
while true do
  local __result = table.pack(__check())
  local __waited = math.round((os.clock() - __start) * 10) / 10
  if __result[1] or __waited >= ${timeoutSeconds} then
    return { met = not not __result[1], seconds = __waited, values = __result }
  end
  task.wait(${intervalSeconds})
end`;
}

export default function register(server: McpServer): void {
  registerClientTool(
    server,
    "wait-for-condition",
    {
      title: "Wait until something happens in the game",
      description:
        "Check Luau code in the active Roblox client again and again until its first returned value is truthy, then return the values. Use instead of repeated get-data-by-code calls, for example to wait for a round to end. Returns met=false with the last values when the time is up. Ends with an error when the client changes place.",
      inputSchema: z.object({
        code: z.string().describe("Luau that returns the condition first and optional details after it, e.g. `return Humanoid.Health <= 0, Humanoid.Health`. It runs on every check, so only read state in it."),
        timeoutSeconds: z.number().min(1).max(110).describe("Longest wait (default: 30, max: 110).").optional().default(30),
        intervalSeconds: z.number().min(0.05).max(30).describe("Time between checks (default: 0.5).").optional().default(0.5),
        threadContext: threadContextSchema,
        maxOutputChars: maxOutputCharsSchema,
      }),
    },
    async ({ code, timeoutSeconds, intervalSeconds, threadContext, maxOutputChars }) =>
      sendAndWait({
        type: "get-data-by-code",
        data: {
          source: sourceWithThreadContext(conditionSource(code, timeoutSeconds, intervalSeconds), threadContext),
          maxStringChars: normalizeMaxOutputChars(maxOutputChars),
        },
        timeoutMs: (timeoutSeconds + intervalSeconds + 5) * 1000,
        maxOutputChars,
        stampClient: true,
        failureMessage: (response) => "Failed to wait for the condition: " + describeResponse(response),
      })
  );
}
