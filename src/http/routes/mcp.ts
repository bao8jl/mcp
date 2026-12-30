import { createHash, randomUUID } from "node:crypto";
import type { IncomingMessage, ServerResponse } from "node:http";
import { StreamableHTTPServerTransport } from "@modelcontextprotocol/sdk/server/streamableHttp.js";
import { isInitializeRequest } from "@modelcontextprotocol/sdk/types.js";

import { SERVER_NAME } from "../../config.js";
import { readJsonBody } from "../body.js";
import { createMcpServer } from "../../mcp/server.js";

export interface McpClientInfo {
  name: string | null;
  title: string | null;
  version: string | null;
}

interface McpSession {
  transport: StreamableHTTPServerTransport;
  server: ReturnType<typeof createMcpServer>;
  expiry: NodeJS.Timeout;
  openStreams: number;
  clientInfo: McpClientInfo;
  connectedAt: number;
}

export interface McpSessionSummary extends McpClientInfo {
  id: string;
  connectedAt: number;
}

const sessions = new Map<string, McpSession>();
const SERVER_NAME_HEADER = "x-roblox-mcp-server-name";
const DEFAULT_SESSION_IDLE_TIMEOUT_MS = 10 * 60 * 1000;
const SESSION_IDLE_TIMEOUT_MS = Math.max(
  100,
  Number.parseInt(process.env.ROBLOX_MCP_SESSION_TTL_MS || "", 10) ||
    DEFAULT_SESSION_IDLE_TIMEOUT_MS
);

function jsonRpcError(
  res: ServerResponse,
  status: number,
  message: string
): void {
  res.writeHead(status, {
    "Content-Type": "application/json",
    "Cache-Control": "no-store",
  });
  res.end(
    JSON.stringify({
      jsonrpc: "2.0",
      error: { code: -32000, message },
      id: null,
    })
  );
}

function disposeSession(id: string): void {
  const session = sessions.get(id);
  if (!session) return;
  sessions.delete(id);
  clearTimeout(session.expiry);
  void Promise.allSettled([
    session.transport.close(),
    session.server.close(),
  ]);
}

/** Restarts the idle time. It does not run while the client keeps an event stream open. */
function touchSession(id: string, session: McpSession): void {
  clearTimeout(session.expiry);
  if (session.openStreams > 0) return;
  session.expiry = setTimeout(() => disposeSession(id), SESSION_IDLE_TIMEOUT_MS);
  session.expiry.unref();
}

export function getActiveMcpSessionCount(): number {
  return sessions.size;
}

function cleanInfoString(value: unknown): string | null {
  if (typeof value !== "string") return null;
  const text = value.replace(/[\u0000-\u001f\u007f]/g, "").trim().slice(0, 64);
  return text || null;
}

export function sanitizeClientInfo(body: unknown): McpClientInfo {
  const info = (body as { params?: { clientInfo?: Record<string, unknown> } } | null)?.params?.clientInfo;
  const source = info && typeof info === "object" ? info : {};
  return {
    name: cleanInfoString(source.name),
    title: cleanInfoString(source.title),
    version: cleanInfoString(source.version),
  };
}

export function getActiveMcpSessions(): McpSessionSummary[] {
  return [...sessions.entries()]
    .map(([id, session]) => ({
      id: createHash("sha256").update(id).digest("hex").slice(0, 8),
      ...session.clientInfo,
      connectedAt: session.connectedAt,
    }))
    .sort((a, b) => a.connectedAt - b.connectedAt);
}

function sessionId(req: IncomingMessage): string | null {
  const value = req.headers["mcp-session-id"];
  return typeof value === "string" && value ? value : null;
}

function requestedServerName(req: IncomingMessage): string {
  const value = req.headers[SERVER_NAME_HEADER];
  return typeof value === "string" && /^[a-zA-Z0-9._-]{1,64}$/.test(value)
    ? value
    : SERVER_NAME;
}

export async function POST(
  req: IncomingMessage,
  res: ServerResponse
): Promise<void> {
  let body: unknown;
  try {
    body = await readJsonBody<unknown>(req, 1024 * 1024);
  } catch (error) {
    if (error instanceof RangeError) {
      jsonRpcError(res, 413, "Request body too large.");
      return;
    }
    if (error instanceof SyntaxError) {
      jsonRpcError(res, 400, "Invalid JSON.");
      return;
    }
    throw error;
  }
  const requestedSessionId = sessionId(req);
  const existing = requestedSessionId ? sessions.get(requestedSessionId) : undefined;
  if (existing) {
    touchSession(requestedSessionId!, existing);
    await existing.transport.handleRequest(req, res, body);
    return;
  }

  if (requestedSessionId) {
    jsonRpcError(res, 404, "MCP session not found.");
    return;
  }
  if (!isInitializeRequest(body)) {
    jsonRpcError(res, 400, "An initialize request is required.");
    return;
  }

  let initializedSessionId: string | null = null;
  const clientInfo = sanitizeClientInfo(body);
  const server = createMcpServer(requestedServerName(req));
  const transport = new StreamableHTTPServerTransport({
    sessionIdGenerator: randomUUID,
    enableJsonResponse: true,
    onsessioninitialized: (id) => {
      initializedSessionId = id;
      const session = {
        transport,
        server,
        expiry: setTimeout(() => disposeSession(id), SESSION_IDLE_TIMEOUT_MS),
        openStreams: 0,
        clientInfo,
        connectedAt: Date.now(),
      };
      session.expiry.unref();
      sessions.set(id, session);
    },
  });
  transport.onclose = () => {
    const id = transport.sessionId || initializedSessionId;
    if (id) disposeSession(id);
  };

  await server.connect(transport);
  await transport.handleRequest(req, res, body);
}

export async function GET(
  req: IncomingMessage,
  res: ServerResponse
): Promise<void> {
  const id = sessionId(req);
  const session = id ? sessions.get(id) : undefined;
  if (!session) {
    jsonRpcError(res, 404, "MCP session not found.");
    return;
  }
  session.openStreams += 1;
  touchSession(id!, session);
  res.once("close", () => {
    session.openStreams -= 1;
    touchSession(id!, session);
  });
  await session.transport.handleRequest(req, res);
}

export async function DELETE(
  req: IncomingMessage,
  res: ServerResponse
): Promise<void> {
  const id = sessionId(req);
  const session = id ? sessions.get(id) : undefined;
  if (!session) {
    jsonRpcError(res, 404, "MCP session not found.");
    return;
  }
  await session.transport.handleRequest(req, res);
}
