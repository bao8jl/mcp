import type { IncomingMessage, ServerResponse } from "http";
import { settleRequest } from "../../bridge/handlers/shared/pending-requests.js";
import type { RobloxResponse } from "../../bridge/types.js";
import { readJsonBody } from "../body.js";

export async function POST(req: IncomingMessage, res: ServerResponse): Promise<void> {
  try {
    const data = await readJsonBody<RobloxResponse>(req);
    settleRequest(data);
    res.writeHead(200);
    res.end("OK");
  } catch {
    res.writeHead(400);
    res.end("Invalid JSON");
  }
}
