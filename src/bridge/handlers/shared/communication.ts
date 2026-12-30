import crypto from "crypto";
import { WebSocket } from "ws";
import { TOOL_RESPONSE_TIMEOUT } from "../../../config.js";
import type {
  DispatchResult,
  RobloxClient,
  RobloxResponse,
  ResponseResolver,
} from "../../types.js";
import { getActiveClientId, resolveTargetClient } from "./registry.js";
import { completeExecution, recordExecution, type ExecutionOrigin } from "./execution-history.js";

const MAX_PENDING_HTTP_COMMANDS = 100;

// ─── Pending requests ─────────────────────────────────────────────────────────
export const httpResponseResolvers: Map<string, ResponseResolver> = new Map();

export function resetPrimaryState(): void {
  httpResponseResolvers.clear();
}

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

// ─── Response waiter ──────────────────────────────────────────────────────────
export function GetResponseOfIdFromClient(
  id: string,
  timeoutMs: number = TOOL_RESPONSE_TIMEOUT
): Promise<RobloxResponse> {
  return new Promise((resolve) => {
    let settled = false;
    let timeout: NodeJS.Timeout;

    const resolveOnce: ResponseResolver = (data) => {
      if (settled) return;
      settled = true;
      clearTimeout(timeout);
      resolve(data);
    };

    timeout = setTimeout(() => {
      httpResponseResolvers.delete(id);
      resolveOnce({
        id,
        output: undefined,
        timedOut: true,
        error: `Timed out waiting for response after ${timeoutMs}ms.`,
      });
    }, timeoutMs);

    httpResponseResolvers.set(id, resolveOnce);
  });
}

// ─── High-level dispatch ──────────────────────────────────────────────────────
export function SendArbitraryDataToClient(
  type: string,
  data: Record<string, unknown>,
  id?: string,
  clientId: string | undefined = getActiveClientId(),
  origin: ExecutionOrigin = "mcp"
): DispatchResult {
  const target = resolveTargetClient(clientId);
  if (!target) return clientId !== undefined ? "INVALID_CLIENT" : null;

  const requestId = id ?? crypto.randomUUID();
  const message = { id: requestId, ...data, type };

  recordExecution(requestId, target.clientId, type, data, origin);
  SendToClient(target, JSON.stringify(message));

  return requestId;
}

// ─── Route a response from a Roblox client ────────────────────────────────────
export function handleRobloxResponse(data: RobloxResponse): void {
  if (!data.id) return;
  completeExecution(data);

  const resolver = httpResponseResolvers.get(data.id);
  if (resolver) {
    resolver(data);
    httpResponseResolvers.delete(data.id);
  }
}
