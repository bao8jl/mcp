import { describeLastDeparture, formatActiveClientListForTool, getActiveClients } from "../bridge/handlers/shared/registry.js";
import type { ToolTextResponse } from "./factory.js";

/** Says who is connected, or who left last, so that the next call can be right. */
export function noClientError(wantedId?: string): ToolTextResponse {
  const text = getActiveClients().length > 0
    ? `${wantedId ? `Client ${wantedId} is not connected.` : "Several clients are connected."} Pass clientId or use set-active-client with one of these:\n${formatActiveClientListForTool()}`
    : `No Roblox client is connected. ${describeLastDeparture() ?? "The game has to run with connector.luau loaded, for example from the autoexec folder of the executor."}`;
  return { content: [{ type: "text", text }], isError: true };
}
