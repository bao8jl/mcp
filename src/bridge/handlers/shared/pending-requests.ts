import { TOOL_RESPONSE_TIMEOUT } from "../../../config.js";
import type { RobloxResponse } from "../../types.js";
import { completeExecution } from "./execution-history.js";

interface PendingRequest {
  clientId: string;
  resolve?: (response: RobloxResponse) => void;
}

const requests = new Map<string, PendingRequest>();

export function trackRequest(id: string, clientId: string): void {
  requests.set(id, { clientId });
}

/** Resolves with the answer, or with an error once the time is up or the client is gone. */
export function waitForResponse(
  id: string,
  timeoutMs: number = TOOL_RESPONSE_TIMEOUT
): Promise<RobloxResponse> {
  const request = requests.get(id);
  if (!request) return Promise.resolve(clientLeftResponse(id));
  return new Promise((resolve) => {
    const timeout = setTimeout(() => {
      requests.delete(id);
      resolve({
        id,
        timedOut: true,
        error: `Timed out waiting for response after ${timeoutMs}ms.`,
      });
    }, timeoutMs);
    request.resolve = (response) => {
      clearTimeout(timeout);
      resolve(response);
    };
  });
}

export function settleRequest(response: RobloxResponse): void {
  if (!response.id) return;
  completeExecution(response);
  const request = requests.get(response.id);
  requests.delete(response.id);
  request?.resolve?.(response);
}

function clientLeftResponse(id: string): RobloxResponse {
  return {
    id,
    clientLeft: true,
    error: "The client left the place, closed or lost the connection before it answered.",
  };
}

/** The answers to these requests can no longer arrive, so nobody has to wait for the timeout. */
export function failRequestsOf(clientId: string): void {
  for (const [id, request] of requests) {
    if (request.clientId === clientId) settleRequest(clientLeftResponse(id));
  }
}
