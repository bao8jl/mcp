import fs from "node:fs";
import path from "node:path";
import type { IncomingMessage, ServerResponse } from "node:http";
import { assetsDir } from "../../paths.js";

const iconsDir = path.join(assetsDir, "dashboard", "harness-icons");
const cache = new Map<string, string>();

export function GET(_req: IncomingMessage, res: ServerResponse, url: URL): void {
  const name = url.searchParams.get("name") || "";
  if (!/^[a-zA-Z0-9-]{1,48}$/.test(name)) {
    res.writeHead(400);
    res.end("Invalid icon name");
    return;
  }
  let svg = cache.get(name);
  if (svg === undefined) {
    try {
      svg = fs.readFileSync(path.join(iconsDir, name + ".svg"), "utf8");
      cache.set(name, svg);
    } catch {
      res.writeHead(404);
      res.end("Icon not found");
      return;
    }
  }
  res.writeHead(200, {
    "Content-Type": "image/svg+xml; charset=utf-8",
    "Cache-Control": "public, max-age=86400",
    "Content-Security-Policy": "default-src 'none'; style-src 'unsafe-inline'",
    "X-Content-Type-Options": "nosniff",
  });
  res.end(svg);
}
