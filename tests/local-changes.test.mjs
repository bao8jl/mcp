import assert from "node:assert/strict";
import { spawn } from "node:child_process";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import test from "node:test";
import { fileURLToPath } from "node:url";
import { WebSocket } from "ws";
import { isTrustedRequest } from "../dist/http/local-admin.js";
import { conditionSource } from "../dist/tools/impl/inspection/wait-for-condition.js";
import { clearAdapter } from "../scripts/package-command.mjs";
import { ensureExecutor } from "../dist/platform/executor.js";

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

test("a link opens the dashboard and nothing else", () => {
  const link = { "sec-fetch-site": "cross-site", "sec-fetch-mode": "navigate", "sec-fetch-dest": "document" };
  const trusted = (method, url, headers = {}) =>
    isTrustedRequest({ ...request("127.0.0.1", { ...link, ...headers }), method, url }, false);
  assert.equal(trusted("GET", "/"), true);
  assert.equal(trusted("GET", "/api/status"), false);
  assert.equal(trusted("POST", "/"), false);
  assert.equal(trusted("GET", "/", { "sec-fetch-dest": "iframe" }), false);
  assert.equal(trusted("GET", "/", { "sec-fetch-mode": "no-cors" }), false);
  assert.equal(trusted("GET", "/", { host: "evil.example:16384" }), false);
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

async function startCore(t, corePort, env = {}) {
  const core = spawn(process.execPath, [path.join(root, "dist", "core.js")], {
    env: { ...process.env, ROBLOX_MCP_PORT: String(corePort), ROBLOX_MCP_ALLOW_REMOTE: "", ...env }, stdio: "ignore",
  });
  t.after(() => core.kill());
  for (let i = 0; i < 100; i += 1) {
    if (await fetch(`http://127.0.0.1:${corePort}/api/server-info`).then((r) => r.ok, () => false)) return;
    await new Promise((resolve) => setTimeout(resolve, 50));
  }
  assert.fail("the core did not start");
}

test("an open event stream keeps its session, a silent session ends, and no process is tracked without a local decompiler", async (t) => {
  const home = fs.mkdtempSync(path.join(os.tmpdir(), "roblox-mcp-home-"));
  t.after(() => fs.rmSync(home, { recursive: true, force: true }));
  await startCore(t, port + 1, { ROBLOX_MCP_SESSION_TTL_MS: "400", USERPROFILE: home, HOME: home });
  const url = `http://127.0.0.1:${port + 1}/mcp`;
  const headers = { "Content-Type": "application/json", Accept: "application/json, text/event-stream" };
  const open = async () => {
    const response = await fetch(url, { method: "POST", headers, body: JSON.stringify({
      jsonrpc: "2.0", id: 1, method: "initialize",
      params: { protocolVersion: "2025-06-18", capabilities: {}, clientInfo: { name: "t", version: "1" } },
    }) });
    await response.text();
    return response.headers.get("mcp-session-id");
  };
  const status = async (id) => {
    const response = await fetch(url, { method: "POST", headers: { ...headers, "Mcp-Session-Id": id }, body: JSON.stringify({ jsonrpc: "2.0", id: 2, method: "tools/list" }) });
    await response.text();
    return response.status;
  };
  const [streaming, silent] = [await open(), await open()];
  const stop = new AbortController();
  t.after(() => stop.abort());
  const stream = await fetch(url, { headers: { Accept: "text/event-stream", "Mcp-Session-Id": streaming }, signal: stop.signal });
  assert.equal(stream.status, 200);
  await new Promise((resolve) => setTimeout(resolve, 900));
  assert.equal(await status(streaming), 200);
  assert.equal(await status(silent), 404);
  stop.abort();
  await new Promise((resolve) => setTimeout(resolve, 900));
  assert.equal(await status(streaming), 404, "the session ends some time after its stream");
  assert.equal(fs.existsSync(path.join(home, ".roblox-mcp", "runtime")), false);
});

test("a running core refuses foreign pages and passes on what execute reports", async (t) => {
  await startCore(t, port);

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

test("a build replaces the adapter while a chat still uses it", async (t) => {
  const folder = fs.mkdtempSync(path.join(os.tmpdir(), "mcp-build-"));
  const name = process.platform === "win32" ? "roblox-mcp-adapter.exe" : "roblox-mcp-adapter";
  const file = path.join(folder, name), spare = path.join(folder, "spare");
  fs.mkdirSync(spare);
  const build = () => fs.copyFileSync(path.join(root, "dist", name), file);
  build();
  const adapter = spawn(file, [], {
    env: { ...process.env, ROBLOX_MCP_SERVER_ROOT: folder, ROBLOX_MCP_ADAPTER_ACTIVE_URL: "http://127.0.0.1:9" },
    stdio: ["pipe", "ignore", "ignore"],
  });
  const closed = new Promise((resolve) => adapter.once("close", resolve));
  t.after(async () => {
    adapter.kill();
    await closed;
    fs.rmSync(folder, { recursive: true, force: true });
  });
  await new Promise((resolve) => adapter.once("spawn", resolve));

  clearAdapter(file, spare);
  build();
  assert.equal(adapter.exitCode, null, "the running adapter goes on");
  adapter.stdin.end();
  await closed;
  clearAdapter(file, spare);
  assert.deepEqual(fs.readdirSync(spare), [], "what was set aside is removed once it is free");
  assert.equal(fs.existsSync(file), false);
});

test("the executor is started only when it is not running", { skip: process.platform !== "win32" }, async (t) => {
  const folder = fs.mkdtempSync(path.join(os.tmpdir(), "mcp executor "));
  t.after(() => fs.rmSync(folder, { recursive: true, force: true }));
  const shortcut = path.join(folder, "start me.vbs"), mark = path.join(folder, "started");
  assert.match(await ensureExecutor("not-running.exe", shortcut), /is missing/);
  fs.writeFileSync(shortcut, `CreateObject("Scripting.FileSystemObject").CreateTextFile("${mark}").Close`);
  assert.equal(await ensureExecutor(path.basename(process.execPath), shortcut), "");
  assert.equal(fs.existsSync(mark), false);
  assert.equal(await ensureExecutor("not-running.exe", shortcut), "Potassium was started. ");
  for (let i = 0; i < 100 && !fs.existsSync(mark); i++) await new Promise((resolve) => setTimeout(resolve, 50));
  assert.ok(fs.existsSync(mark));
  await new Promise((resolve) => setTimeout(resolve, 300));
});
