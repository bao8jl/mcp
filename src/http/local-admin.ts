import crypto from "node:crypto";
import type { IncomingMessage } from "node:http";

export const LOCAL_ADMIN_HEADER = "x-roblox-mcp-admin-token";

const localAdminToken = crypto.randomBytes(32).toString("base64url");

export function isLoopbackAddress(address: string | undefined): boolean {
  const normalized = address?.replace(/^\[|\]$/g, "");
  return (
    normalized === "127.0.0.1" ||
    normalized === "::1" ||
    normalized === "::ffff:127.0.0.1" ||
    normalized === "localhost"
  );
}

/** Opening the dashboard from a link. The other site only opens the page in a tab and cannot read or steer it. */
function opensDashboard(req: IncomingMessage): boolean {
  return (
    req.method === "GET" && req.url === "/" &&
    req.headers["sec-fetch-mode"] === "navigate" && req.headers["sec-fetch-dest"] === "document"
  );
}

function requestIsSameOrigin(req: IncomingMessage, allowRemoteHost = false): boolean {
  const fetchSite = req.headers["sec-fetch-site"];
  if (typeof fetchSite === "string" && fetchSite !== "same-origin" && fetchSite !== "none" && !opensDashboard(req)) {
    return false;
  }

  const origin = req.headers.origin;
  const host = req.headers.host;
  if (!host) return false;
  let hostName: string;
  try {
    hostName = new URL(`http://${host}`).hostname;
  } catch {
    return false;
  }
  if (!allowRemoteHost && !isLoopbackAddress(hostName)) return false;
  if (!origin) return true;
  try {
    const parsed = new URL(origin);
    // Executors open WebSockets with a ws: origin; browsers never send one.
    return ["http:", "https:", "ws:", "wss:"].includes(parsed.protocol) && parsed.host === host;
  } catch {
    return false;
  }
}

function tokensMatch(received: string): boolean {
  const expected = Buffer.from(localAdminToken);
  const actual = Buffer.from(received);
  return expected.length === actual.length && crypto.timingSafeEqual(expected, actual);
}

export function canIssueLocalAdminToken(req: IncomingMessage): boolean {
  return isLoopbackAddress(req.socket.remoteAddress) && requestIsSameOrigin(req);
}

/** Other devices can run code in the game through this server, so they are let in only on request. */
export function remoteAccessAllowed(env: NodeJS.ProcessEnv = process.env): boolean {
  return env.ROBLOX_MCP_ALLOW_REMOTE === "1";
}

/** Rejects other devices and pages of other sites. */
export function isTrustedRequest(req: IncomingMessage, allowRemote = remoteAccessAllowed()): boolean {
  const trusted = (allowRemote || isLoopbackAddress(req.socket.remoteAddress)) && requestIsSameOrigin(req, allowRemote);
  if (!trusted) {
    const { host, origin } = req.headers;
    console.error(`[Access] Refused ${req.method} ${req.url} from ${req.socket.remoteAddress} (host=${host}, origin=${origin}).`);
  }
  return trusted;
}

export function getLocalAdminToken(): string {
  return localAdminToken;
}

export function isAuthorizedLocalAdminRequest(req: IncomingMessage): boolean {
  if (!canIssueLocalAdminToken(req)) return false;
  const header = req.headers[LOCAL_ADMIN_HEADER];
  return typeof header === "string" && tokensMatch(header);
}
