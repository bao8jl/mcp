import assert from "node:assert/strict";
import { spawn } from "node:child_process";
import path from "node:path";
import test from "node:test";
import { fileURLToPath } from "node:url";
import { WebSocket } from "ws";
import { isTrustedRequest } from "../dist/http/local-admin.js";
import { conditionSource } from "../dist/tools/impl/inspection/wait-for-condition.js";

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..");
const port = 20000 + Math.floor(Math.random() * 20000);
const base = `http://127.0.0.1:${port}`;

const request = (remoteAddress, headers) => ({ socket: { remoteAddress }, headers: { host: "localhost:16384", ...headers } });

test("only this computer is trusted unless remote access is allowed", () => {
  assert.equal(isTrustedRequest(request("::1", {}), false), true);
  assert.equal(isTrustedRequest(request("127.0.0.1", { origin: "http://localhost:16384" }), false), true);
  assert.equal(isTrustedRequest(request("::1", { origin: "ws://localhost:16384" }), false), true);
  assert.equal(isTrustedRequest(request("::1", { origin: "ws://example.com" }), false), false);
  assert.equal(isTrustedRequest(request("192.168.1.9", {}), false), false);
  assert.equal(isTrustedRequest(request("192.168.1.9", { host: "192.168.1.2:16384" }), true), true);
  // Pages of other sites stay out even then, also when a foreign name points at this computer.
  for (const allowRemote of [false, true]) {
    assert.equal(isTrustedRequest(request("127.0.0.1", { origin: "https://example.com" }), allowRemote), false);
    assert.equal(isTrustedRequest(request("127.0.0.1", { "sec-fetch-site": "cross-site" }), allowRemote), false);
  }
  assert.equal(isTrustedRequest(request("127.0.0.1", { host: "evil.example:16384" }), false), false);
});

test("the condition keeps the code on its first lines and bounds the wait", () => {
  const source = conditionSource("return true -- note", 5, 0.5);
  assert.match(source, /^local __check = function\(\) return true -- note\nend/);
  assert.match(source, /__waited >= 5/);
});

async function post(type, body, headers = {}) {
  const response = await fetch(`${base}/api/tool`, {
    method: "POST", headers: { "Content-Type": "text/plain", ...headers }, body: JSON.stringify({ type, ...body }),
  });
  return { status: response.status, body: await response.json() };
}

test("a running core refuses foreign pages and passes on what execute reports", async (t) => {
  const core = spawn(process.execPath, [path.join(root, "dist", "core.js")], {
    env: { ...process.env, ROBLOX_MCP_PORT: String(port), ROBLOX_MCP_ALLOW_REMOTE: "" }, stdio: "ignore",
  });
  t.after(() => core.kill());
  for (let i = 0; i < 100; i += 1) {
    if (await fetch(`${base}/api/server-info`).then((r) => r.ok, () => false)) break;
    await new Promise((resolve) => setTimeout(resolve, 50));
  }

  assert.equal((await post("get-data-by-code", { code: "return 1" }, { Origin: "https://example.com" })).status, 403);
  const foreign = new WebSocket(`ws://127.0.0.1:${port}`, { origin: "https://example.com" });
  await assert.rejects(new Promise((resolve, reject) => { foreign.on("open", resolve); foreign.on("error", reject); }), /401|403/);

  const seen = [];
  const game = new WebSocket(`ws://127.0.0.1:${port}`);
  t.after(() => game.terminate());
  const registered = new Promise((resolve) => {
    game.on("message", (raw) => {
      const message = JSON.parse(raw);
      if (message.type === "registered") return resolve();
      seen.push(message);
      if (message.type === "execute") {
        game.send(JSON.stringify(message.source.endsWith("bad")
          ? { id: message.id, error: "mcp:1: syntax" }
          : { id: message.id, output: message.source.endsWith("loop") ? "running" : "finished" }));
      }
    });
  });
  game.on("open", () => game.send(JSON.stringify({ type: "register", username: "Test", placeId: 1, jobId: "a", sessionId: "s" })));
  await registered;

  const { Client } = await import("@modelcontextprotocol/sdk/client/index.js");
  const { StreamableHTTPClientTransport } = await import("@modelcontextprotocol/sdk/client/streamableHttp.js");
  const client = new Client({ name: "test", version: "1" });
  await client.connect(new StreamableHTTPClientTransport(new URL(`${base}/mcp`)));
  t.after(() => client.close());
  const run = async (code) => {
    const result = await client.callTool({ name: "execute", arguments: { code } });
    return [Boolean(result.isError), result.content[0].text];
  };
  assert.deepEqual(await run("bad"), [true, "Code failed: mcp:1: syntax"]);
  assert.match((await run("ok"))[1], /finished without an error/);
  assert.match((await run("loop"))[1], /still running after 2 s/);
  assert.equal(seen[0].waitSeconds, 2);
});
