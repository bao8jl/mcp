import type { McpServer } from "@modelcontextprotocol/sdk/server/mcp.js";
import { registerClientTool } from "../../client-routing.js";
import fs from "fs";
import { z } from "zod";
import { executeAndReport, toolTextResponse } from "../../factory.js";
import { threadContextSchema, waitSecondsSchema } from "../../schemas.js";

export default function register(server: McpServer): void {
  registerClientTool(
    server,
    "execute-file",
    {
      title: "Execute a Luau file in the Roblox Game Client",
      description:
        "Execute a local .luau or .lua file in the active Roblox client. Reports compile errors with their line, and the printed lines and runtime errors until the code ends or waitSeconds is over; later ones are in get-console-output.",
      inputSchema: z.object({
        filePath: z
          .string()
          .describe("The absolute path to the .luau or .lua file to execute"),
        threadContext: threadContextSchema,
        waitSeconds: waitSecondsSchema,
      }),
    },
    async ({ filePath, threadContext, waitSeconds }) => {
      if (!fs.existsSync(filePath)) {
        return toolTextResponse(`File not found: ${filePath}`, {}, true);
      }

      const code = fs.readFileSync(filePath, "utf-8");
      console.error(`Executing file ${filePath} in thread ${threadContext}...`);

      return executeAndReport({
        source: code,
        threadContext,
        label: filePath,
        waitSeconds,
        name: filePath,
      });
    }
  );
}
