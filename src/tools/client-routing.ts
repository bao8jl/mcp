import type { McpServer } from "@modelcontextprotocol/sdk/server/mcp.js";
import type { CallToolResult } from "@modelcontextprotocol/sdk/types.js";
import { z } from "zod";
import {
  resolveSessionClient,
  resolveTargetClient,
  waitForReturningClient,
  withClientSelection,
  type ClientSelection,
} from "../bridge/handlers/shared/registry.js";
import { noClientError } from "./errors.js";

/** These work without a client, so they take no clientId for routing. */
const MANAGEMENT_TOOLS = new Set(["list-clients", "set-active-client", "wait-for-client", "auto-load"]);
const selections = new WeakMap<McpServer, ClientSelection>();
const clientIdSchema = z.string().trim().min(1).max(160).describe(
  "Target client ID (or unique prefix) from list-clients. Overrides this session's default for this call only; use for concurrent multi-client work."
);

export function registerClientTool<Shape extends z.ZodRawShape = {}>(
  server: McpServer,
  name: string,
  config: { title: string; description: string; inputSchema?: z.ZodObject<Shape> },
  callback: (args: z.output<z.ZodObject<Shape>>) => CallToolResult | Promise<CallToolResult>
): void {
  let selection = selections.get(server);
  if (!selection) {
    selection = {};
    selections.set(server, selection);
  }
  const sessionSelection = selection;
  const management = MANAGEMENT_TOOLS.has(name);
  const schema = config.inputSchema ?? z.object({});
  const inputSchema = management ? schema : schema.extend({ clientId: clientIdSchema.optional() });

  server.registerTool(name, { ...config, inputSchema }, async (args) => {
    await waitForReturningClient();
    const requested = !management ? (args as { clientId?: string }).clientId : undefined;
    let clientId = requested ?? sessionSelection.clientId;
    if (!management) {
      const target = requested ? resolveTargetClient(requested) : resolveSessionClient(sessionSelection);
      if (!target) return await noClientError(clientId);
      clientId = target.clientId;
    }
    // Pin the target for the whole async call, including cache reads and result stamps.
    return withClientSelection(sessionSelection, clientId, () =>
      callback(args as z.output<z.ZodObject<Shape>>)
    );
  });
}
