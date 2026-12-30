import type { McpServer } from "@modelcontextprotocol/sdk/server/mcp.js";
import { registerClientTool } from "../../client-routing.js";
import { z } from "zod";
import { executeAndReport, sourceWithThreadContext } from "../../factory.js";
import { threadContextSchema, waitSecondsSchema } from "../../schemas.js";

export default function register(server: McpServer): void {
  registerClientTool(
    server,
    "execute",
    {
      title: "Execute Code in the Roblox Game Client",
      description:
        "Execute Luau in the active Roblox client without returning values. Reports compile errors with their line, and runtime errors raised while waiting; later errors appear only in get-console-output. Use get-data-by-code when you need returned values.",
      inputSchema: z.object({
        code: z
          .string()
          .describe(
            "The code to execute in the Roblox Game Client. This tool does NOT return output - use get-data-by-code if you need to retrieve data."
          ),
        threadContext: threadContextSchema,
        waitSeconds: waitSecondsSchema,
      }),
    },
    async ({ code, threadContext, waitSeconds }) => {
      console.error(`Executing code in thread ${threadContext}...`);
      return executeAndReport({
        source: sourceWithThreadContext(code, threadContext),
        waitSeconds,
        name: "Code",
      });
    }
  );
}
