import crypto from "crypto";
import { WebSocket } from "ws";
import type { RobloxClient } from "../../types.js";
import { getActiveClientId, resolveTargetClient } from "./registry.js";
import { recordExecution, type ExecutionOrigin } from "./execution-history.js";
import { trackRequest } from "./pending-requests.js";

const MAX_PENDING_HTTP_COMMANDS = 100;

// ─── Low-level send ───────────────────────────────────────────────────────────
export function SendToClient(target: RobloxClient, message: string): void {
  if (target.transport === "ws" && target.ws && target.ws.readyState === WebSocket.OPEN) {
    target.ws.send(message);
  } else if (target.transport === "http") {
    if (target.pendingHttpCommands.length >= MAX_PENDING_HTTP_COMMANDS) {
      target.pendingHttpCommands.shift();
    }
    target.pendingHttpCommands.push(message);

    const waiter = target.pendingPollResolve;
    if (waiter) {
      target.pendingPollResolve = null;
      const batch = target.pendingHttpCommands;
      target.pendingHttpCommands = [];
      waiter(batch);
    }
  }
}

// ─── High-level dispatch ──────────────────────────────────────────────────────
/** Returns the request id, or null when there is no such client. */
export function SendArbitraryDataToClient(
  type: string,
  data: Record<string, unknown>,
  id?: string,
  clientId: string | undefined = getActiveClientId(),
  origin: ExecutionOrigin = "mcp"
): string | null {
  const target = resolveTargetClient(clientId);
  if (!target) return null;

  const requestId = id ?? crypto.randomUUID();
  const message = { id: requestId, ...data, type };

  recordExecution(requestId, target.clientId, type, data, origin);
  trackRequest(requestId, target.clientId);
  SendToClient(target, JSON.stringify(message));

  return requestId;
}
