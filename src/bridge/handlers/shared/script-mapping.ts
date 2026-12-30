import type { RobloxClient } from "../../types.js";
import { GetResponseOfIdFromClient, SendArbitraryDataToClient } from "./communication.js";
import { getScriptSourceIndex } from "./script-source-store.js";

const ACKNOWLEDGE_TIMEOUT_MS = 3000;
const requested = new WeakSet<RobloxClient>();

/**
 * The client decompiles its scripts on the first search. Starts that and waits up to waitMs,
 * so the first search usually sees every script; afterwards it returns at once.
 */
export async function ensureScriptMapping(target: RobloxClient, waitMs = 20000): Promise<void> {
  const isMapped = () => {
    const index = getScriptSourceIndex({
      clientId: target.clientId,
      placeId: target.placeId,
      jobId: target.jobId,
    });
    return index.hasFinishedMapping && index.sourcesToMap > 0;
  };
  if (requested.has(target) || isMapped()) return;
  const callId = SendArbitraryDataToClient("start-script-mapping", {}, undefined, target.clientId);
  if (!callId || callId === "INVALID_CLIENT") return;
  const response = await GetResponseOfIdFromClient(callId, ACKNOWLEDGE_TIMEOUT_MS);
  // Older connectors do not answer: they map everything when they connect.
  requested.add(target);
  if (response.output !== "started") return;

  const deadline = Date.now() + waitMs;
  while (Date.now() < deadline) {
    await new Promise((resolve) => setTimeout(resolve, 250));
    if (isMapped()) return;
  }
}
