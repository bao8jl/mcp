import type { McpServer } from "@modelcontextprotocol/sdk/server/mcp.js";
import { registerClientTool } from "../../client-routing.js";
import { z } from "zod";
import { executeAndReport } from "../../factory.js";
import { threadContextSchema, waitSecondsSchema } from "../../schemas.js";

export default function register(server: McpServer): void {
  registerClientTool(
    server,
    "execute",
    {
      title: "Execute Code in the Roblox Game Client",
      description:
        "Execute Luau in the active Roblox client. Reports compile errors with their line, and the printed lines and runtime errors until the code ends or waitSeconds is over; later ones are in get-console-output. Use get-data-by-code when you need returned values.",
      inputSchema: z.object({
        code: z
          .string()
          .describe(
            "The code to execute in the Roblox Game Client. Returned values are ignored; use print or get-data-by-code to retrieve data."
          ),
        threadContext: threadContextSchema,
        waitSeconds: waitSecondsSchema,
      }),
    },
    async ({ code, threadContext, waitSeconds }) => {
      console.error(`Executing code in thread ${threadContext}...`);
      return executeAndReport({
        source: code,
        threadContext,
        waitSeconds,
        name: "Code",
      });
    }
  );
}
