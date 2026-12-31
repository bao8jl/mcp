import { describeLastDeparture, formatActiveClientListForTool, getActiveClients } from "../bridge/handlers/shared/registry.js";
import { describeRobloxEnd } from "../platform/roblox-log.js";
import type { ToolTextResponse } from "./factory.js";

/** Says who is connected, or who left last, so that the next call can be right. */
export async function noClientError(wantedId?: string): Promise<ToolTextResponse> {
  const text = getActiveClients().length > 0
    ? `${wantedId ? `Client ${wantedId} is not connected.` : "Several clients are connected."} Pass clientId or use set-active-client with one of these:\n${formatActiveClientListForTool()}`
    : `No Roblox client is connected. ${describeLastDeparture() ?? "The game has to run with connector.luau loaded, for example from the autoexec folder of the executor."} ${await describeRobloxEnd()}`.trimEnd();
  return { content: [{ type: "text", text }], isError: true };
}
