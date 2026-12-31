import crypto from "crypto";
import { AsyncLocalStorage } from "node:async_hooks";
import { WebSocket } from "ws";
import { HTTP_POLL_TIMEOUT, serverStartTime } from "../../../config.js";
import type { RobloxClient } from "../../types.js";
import { clearScriptSourceIndex } from "./script-source-store.js";
import { clearDecompilerHealthForClient } from "../../../decompiler/health.js";
import { clearExecutions } from "./execution-history.js";
import { failRequestsOf } from "./pending-requests.js";

const clientRegistry: Map<string, RobloxClient> = new Map();
const wsToClientId: Map<WebSocket, string> = new Map();
const HTTP_CLIENT_RETENTION_MS = HTTP_POLL_TIMEOUT * 2;
export const WS_CLIENT_RETENTION_MS = 60000;

let activeClientId: string | undefined = undefined;
let lastDeparture: { username: string; placeName: string; at: number } | undefined;

export interface ClientSelection {
  clientId?: string;
  /** The account of that client, which gets a new client id in every place. */
  userId?: number;
  /** Set with set-active-client, so another account must not take its place. */
  chosen?: boolean;
  /** The client that the last identity stamp of this session named. */
  stampedClientId?: string;
}

const toolClientContext = new AsyncLocalStorage<{
  clientId?: string;
  selection: ClientSelection;
}>();

export function withClientSelection<T>(
  selection: ClientSelection,
  clientId: string | undefined,
  callback: () => T
): T {
  return toolClientContext.run({ selection, clientId }, callback);
}

function isClientActive(entry: RobloxClient): boolean {
  if (entry.transport === "ws") {
    return Boolean(entry.ws && entry.ws.readyState === WebSocket.OPEN);
  }
  return Date.now() - entry.lastHttpPoll < HTTP_POLL_TIMEOUT;
}

function noteDeparture(entry: RobloxClient): void {
  failRequestsOf(entry.clientId);
  lastDeparture = { username: entry.username, placeName: entry.placeName, at: Date.now() };
}

export function describeLastDeparture(): string | undefined {
  if (!lastDeparture) return undefined;
  const seconds = Math.round((Date.now() - lastDeparture.at) / 1000);
  return `${lastDeparture.username} left "${lastDeparture.placeName}" ${seconds} s ago; wait-for-client waits for the next place.`;
}

/** The connector tries at least every 4 s, so the game is back within this time after a start of the core. */
const CLIENT_RETURN_MS = 6000;

export async function waitForReturningClient(): Promise<void> {
  while (clientRegistry.size === 0 && !lastDeparture && Date.now() - serverStartTime < CLIENT_RETURN_MS) {
    await new Promise((resolve) => setTimeout(resolve, 100));
  }
}

function removeClient(clientId: string, reason: string): void {
  const entry = clientRegistry.get(clientId);
  if (!entry) return;
  if (entry.disconnectedAt === undefined) noteDeparture(entry);
  if (entry.ws) wsToClientId.delete(entry.ws);
  entry.pendingPollResolve?.([]);
  clientRegistry.delete(clientId);
  if (activeClientId === clientId) activeClientId = undefined;
  clearScriptSourceIndex(clientId);
  clearDecompilerHealthForClient(clientId);
  clearExecutions(clientId);
  console.error(`[Registry] Client ${reason}: ${clientId}`);
}

function isClientExpired(entry: RobloxClient, now: number): boolean {
  if (entry.transport === "http") {
    return now - entry.lastHttpPoll >= HTTP_CLIENT_RETENTION_MS;
  }

  if (entry.disconnectedAt === undefined) {
    return false;
  }

  return now - entry.disconnectedAt >= WS_CLIENT_RETENTION_MS;
}

export function cleanupInactiveHttpClients(now = Date.now()): number {
  let removed = 0;
  for (const [clientId, entry] of clientRegistry) {
    if (!isClientExpired(entry, now)) {
      continue;
    }

    removeClient(clientId, "expired");
    removed += 1;
  }

  return removed;
}

export function detachClientSocket(clientId: string, ws: WebSocket): void {
  wsToClientId.delete(ws);

  const entry = clientRegistry.get(clientId);
  if (!entry || entry.ws !== ws) {
    return;
  }

  entry.ws = undefined;
  entry.disconnectedAt = Date.now();
  noteDeparture(entry);
  console.error(`[Registry] Client socket closed, keeping session for reconnect: ${clientId}`);
}

const cleanupTimer = setInterval(cleanupInactiveHttpClients, HTTP_POLL_TIMEOUT);
cleanupTimer.unref();

function findClientBySessionId(sessionId: string): RobloxClient | undefined {
  for (const entry of clientRegistry.values()) {
    if (entry.sessionId === sessionId) return entry;
  }
  return undefined;
}

function findUniqueClientByIdOrPrefix(clientId: string): RobloxClient | undefined {
  const normalized = clientId.trim();
  if (!normalized) return undefined;

  const exact = clientRegistry.get(normalized);
  if (exact) return exact;

  const matches = getActiveClients().filter((entry) => entry.clientId.startsWith(normalized));
  return matches.length === 1 ? matches[0] : undefined;
}

export function getActiveClientId(): string | undefined {
  const context = toolClientContext.getStore();
  if (context) return context.clientId;
  if (!activeClientId) return undefined;
  const active = clientRegistry.get(activeClientId);
  if (!active || !isClientActive(active)) {
    activeClientId = undefined;
    return undefined;
  }
  return activeClientId;
}

export function setActiveClientId(clientId: string): void {
  const context = toolClientContext.getStore();
  if (context) {
    context.selection.clientId = clientId;
    context.selection.userId = clientRegistry.get(clientId)?.userId;
    context.selection.chosen = true;
    context.clientId = clientId;
    return;
  }
  activeClientId = clientId;
}

export function resetRegistry(): void {
  for (const clientId of [...clientRegistry.keys()]) removeClient(clientId, "reset");
  wsToClientId.clear();
  activeClientId = undefined;
  lastDeparture = undefined;
}

export function registerClient(info: {
  username: string;
  userId: number;
  placeId: number;
  gameId?: number;
  jobId: string;
  placeName: string;
  sessionId?: string;
  transport: "ws" | "http";
  ws?: WebSocket;
}): string {
  const existing = info.sessionId ? findClientBySessionId(info.sessionId) : undefined;
  if (existing) {
    if (existing.ws && existing.ws !== info.ws) {
      wsToClientId.delete(existing.ws);
      failRequestsOf(existing.clientId);
      try {
        existing.ws.close();
      } catch {
        // Best effort cleanup; the new transport below is authoritative.
      }
    }

    existing.pendingPollResolve?.([]);
    existing.username = info.username;
    existing.userId = info.userId;
    existing.placeId = info.placeId;
    existing.gameId = info.gameId;
    existing.jobId = info.jobId;
    existing.placeName = info.placeName;
    existing.sessionId = info.sessionId;
    existing.transport = info.transport;
    existing.ws = info.ws;
    existing.lastHttpPoll = Date.now();
    existing.disconnectedAt = undefined;
    existing.pendingPollResolve = null;

    if (info.ws) {
      wsToClientId.set(info.ws, existing.clientId);
    }

    console.error(
      `[Registry] Client refreshed: ${existing.clientId} (${info.username} @ ${info.placeName}, ${info.transport})`
    );
    return existing.clientId;
  }

  const clientId = crypto.randomUUID();
  const entry: RobloxClient = {
    clientId,
    sessionId: info.sessionId,
    username: info.username,
    userId: info.userId,
    placeId: info.placeId,
    gameId: info.gameId,
    jobId: info.jobId,
    placeName: info.placeName,
    transport: info.transport,
    ws: info.ws,
    connectedAt: Date.now(),
    lastHttpPoll: Date.now(),
    pendingHttpCommands: [],
    pendingPollResolve: null,
  };
  clientRegistry.set(clientId, entry);
  if (info.ws) {
    wsToClientId.set(info.ws, clientId);
  }
  console.error(
    `[Registry] Client registered: ${clientId} (${info.username} @ ${info.placeName}, ${info.transport})`
  );
  return clientId;
}

export function unregisterClient(clientId: string): void {
  removeClient(clientId, "unregistered");
}

export function getClientById(clientId: string): RobloxClient | undefined {
  return clientRegistry.get(clientId);
}

export function getClientIdByWs(ws: WebSocket): string | undefined {
  return wsToClientId.get(ws);
}

export function getActiveClients(): RobloxClient[] {
  const active: RobloxClient[] = [];
  for (const entry of clientRegistry.values()) {
    if (isClientActive(entry)) {
      active.push(entry);
    }
  }
  return active;
}

export function formatActiveClientListForTool(selectedClientId = getActiveClientId(), notes?: Map<string, string>): string {
  const active = getActiveClients();
  if (active.length === 0) {
    return "No Roblox clients are currently connected.";
  }

  // Compact one-line-per-client format to minimize tokens vs pretty JSON.
  return active
    .map((c) => {
      const marker = c.clientId === selectedClientId ? "* " : "  ";
      return (
        `${marker}${c.clientId} | ${c.username ?? "?"} @ ${c.placeName ?? c.placeId} ` +
        `(place=${c.placeId} job=${c.jobId} ${c.transport})${notes?.get(c.clientId) ?? ""}`
      );
    })
    .join("\n");
}

export function resolveTargetClient(clientId?: string): RobloxClient | null {
  if (clientId) {
    const entry = findUniqueClientByIdOrPrefix(clientId);
    if (!entry) return null;
    if (!isClientActive(entry)) return null;
    return entry;
  }

  const active = getActiveClients();
  if (active.length === 0) return null;

  const wsCl = active.filter((c) => c.transport === "ws");
  if (wsCl.length > 0) return wsCl[wsCl.length - 1]!;
  return active.sort((a, b) => b.lastHttpPoll - a.lastHttpPoll)[0]!;
}

/**
 * The client a session's calls go to: the one it used last, the same account after a place change,
 * or the only client there is. A chosen client never gives way to another account.
 */
export function resolveSessionClient(selection: ClientSelection): RobloxClient | null {
  const active = getActiveClients();
  const target =
    active.find((entry) => entry.clientId === selection.clientId) ??
    active.filter((entry) => entry.userId !== 0 && entry.userId === selection.userId).at(-1) ??
    (!selection.chosen && active.length === 1 ? active[0] : undefined);
  if (!target) return null;
  selection.clientId = target.clientId;
  selection.userId = target.userId;
  return target;
}

/** Moves the session to a client it did not use last: a freshly started one, or one of its own account. */
export function adoptNextClient(wanted: { connectedSince?: number; placeId?: number }): boolean {
  const context = toolClientContext.getStore();
  if (!context) return false;
  const { selection } = context;
  const next = getActiveClients().filter((entry) =>
    entry.clientId !== selection.clientId &&
    (wanted.connectedSince === undefined
      ? !selection.userId || entry.userId === selection.userId
      : entry.connectedAt >= wanted.connectedSince) &&
    (wanted.placeId === undefined || entry.placeId === wanted.placeId)
  ).at(-1);
  if (!next) return false;
  context.clientId = selection.clientId = next.clientId;
  selection.userId = next.userId;
  return true;
}

/** Whether a result has to name its client: several are connected, or the session has not met this one. */
export function takeClientNews(clientId: string): boolean {
  const selection = toolClientContext.getStore()?.selection;
  if (!selection) return true;
  const isNews = selection.stampedClientId !== clientId || getActiveClients().length > 1;
  selection.stampedClientId = clientId;
  return isNews;
}
