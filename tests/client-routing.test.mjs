import assert from "node:assert/strict";
import { EventEmitter } from "node:events";
import { Readable } from "node:stream";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import { setTimeout as delay } from "node:timers/promises";
import test from "node:test";
import { Client } from "@modelcontextprotocol/sdk/client/index.js";
import { InMemoryTransport } from "@modelcontextprotocol/sdk/inMemory.js";
import { serverStartTime } from "../dist/config.js";
import { createMcpServer } from "../dist/mcp/server.js";
import {
  detachClientSocket, registerClient, getClientById, resetRegistry, unregisterClient,
  getActiveClientId, setActiveClientId,
} from "../dist/bridge/handlers/shared/registry.js";
import { SendArbitraryDataToClient } from "../dist/bridge/handlers/shared/communication.js";
import { settleRequest } from "../dist/bridge/handlers/shared/pending-requests.js";
import { upsertScriptSources } from "../dist/bridge/handlers/shared/script-source-store.js";
import { autoLoad } from "../dist/bridge/auto-load.js";
import { describeLogEnd } from "../dist/platform/roblox-log.js";
import { POST as toolPost } from "../dist/http/routes/api/tool.js";

test.beforeEach(resetRegistry);
test.afterEach(resetRegistry);

const accounts = new Map();

function roblox(name, place = name) {
  if (!accounts.has(name)) accounts.set(name, accounts.size + 1);
  const id = registerClient({ username: name, userId: accounts.get(name), placeId: 1, jobId: place, placeName: place, transport: "http" });
  return getClientById(id);
}

function gameSocket() {
  const socket = new EventEmitter();
  socket.readyState = 1;
  socket.messages = [];
  socket.send = message => socket.messages.push(JSON.parse(message));
  socket.close = () => { socket.readyState = 3; };
  return socket;
}

function robloxSocket(name, sessionId, ws = gameSocket()) {
  const id = registerClient({ username: name, userId: 90, placeId: 1, jobId: name, placeName: name, sessionId, transport: "ws", ws });
  return { id, ws };
}

async function answer(client, pending, output) {
  settleRequest({ id: (await nextCommand(client)).id, output });
  return (await pending).content[0].text;
}

async function session(t) {
  const server = createMcpServer();
  const client = new Client({ name: "routing-test", version: "1" });
  const [clientTransport, serverTransport] = InMemoryTransport.createLinkedPair();
  await server.connect(serverTransport);
  await client.connect(clientTransport);
  t.after(async () => { await client.close(); await server.close(); });
  return client;
}

function call(client, name, args = {}) {
  return client.callTool({ name, arguments: args });
}

async function nextCommand(client) {
  for (let i = 0; i < 200; i++) {
    if (client.pendingHttpCommands.length) return JSON.parse(client.pendingHttpCommands.shift());
    await delay(5);
  }
  assert.fail(`No command delivered to ${client.username}`);
}

test("session defaults and concurrent per-call targets stay isolated through responses", async (t) => {
  const a = roblox("A"), b = roblox("B");
  const one = await session(t), two = await session(t);
  await call(one, "set-active-client", { clientId: a.clientId });
  await call(two, "set-active-client", { clientId: b.clientId });
  assert.equal(getActiveClientId(), undefined, "MCP selection must not mutate the dashboard default");

  const schemas = (await one.listTools()).tools;
  for (const tool of schemas) {
    if (["list-clients", "set-active-client", "wait-for-client", "auto-load", "screenshot-window", "list-roblox-windows"].includes(tool.name)) continue;
    assert.equal(tool.inputSchema.properties.clientId.type, "string", tool.name);
    assert.ok(!tool.inputSchema.required?.includes("clientId"), tool.name);
  }
  assert.ok(schemas.find(tool => tool.name === "remote-spy").inputSchema.properties.operation);

  const pendingA = call(one, "get-game-info");
  const pendingB = call(two, "get-game-info");
  const [commandA, commandB] = await Promise.all([nextCommand(a), nextCommand(b)]);
  await call(one, "set-active-client", { clientId: b.clientId });
  setActiveClientId(b.clientId);
  settleRequest({ id: commandB.id, output: "only B" });
  settleRequest({ id: commandA.id, output: "only A" });
  const [resultA, resultB] = await Promise.all([pendingA, pendingB]);
  assert.ok(resultA.content[0].text.includes(`[client=${a.clientId} `));
  assert.ok(resultB.content[0].text.includes(`[client=${b.clientId} `));
  assert.match(resultA.content[0].text, /only A/);
  assert.doesNotMatch(resultA.content[0].text, /only B/);

  const explicitA = call(one, "get-game-info", { clientId: a.clientId.slice(0, 12) });
  const explicitB = call(one, "get-game-info", { clientId: b.clientId });
  const [overrideA, overrideB] = await Promise.all([nextCommand(a), nextCommand(b)]);
  settleRequest({ id: overrideB.id, output: "override B" });
  settleRequest({ id: overrideA.id, output: "override A" });
  const overrides = await Promise.all([explicitA, explicitB]);
  assert.ok(overrides[0].content[0].text.includes(a.clientId));
  assert.ok(overrides[1].content[0].text.includes(b.clientId));

  const executed = call(one, "execute", { code: "print('default B')" });
  const execute = await nextCommand(b);
  assert.match(execute.source, /default B/);
  settleRequest({ id: execute.id, output: "finished" });
  await executed;
  assert.equal(a.pendingHttpCommands.length, 0);
  for (const clientId of ["not-a-client", " "]) {
    assert.equal((await call(one, "execute", { code: "must not run", clientId })).isError, true);
  }
  assert.equal((await call(one, "set-active-client", { clientId: " " })).isError, true);
  unregisterClient(b.clientId);
  assert.equal((await call(one, "execute", { code: "must not fall back" })).isError, true);
  assert.equal(a.pendingHttpCommands.length, 0);
});

test("cached scripts and HTTP tool calls use explicit targets without changing defaults", async (t) => {
  const a = roblox("A"), b = roblox("B"), client = await session(t);
  for (const target of [a, b]) {
    upsertScriptSources(target, {
      hasFinishedMapping: true, sourcesToMap: 1, processedSources: 1,
      scripts: [{ debugId: "same-id", path: "game.Shared", source: `return '${target.username}'` }],
    });
  }
  await call(client, "set-active-client", { clientId: a.clientId });
  const results = await Promise.all([a, b].map(target => call(client, "get-script-content", {
    clientId: target.clientId, scriptPath: "game.Shared",
  })));
  for (const [i, target] of [a, b].entries()) {
    assert.ok(results[i].content[0].text.includes(`[client=${target.clientId} `));
    assert.ok(results[i].content[0].text.includes(`return '${target.username}'`));
  }
  const greps = await Promise.all([a, b].map(target => call(client, "script-grep", {
    clientId: target.clientId, query: "return", literal: true,
  })));
  assert.match(greps[0].content[0].text, /return 'A'/);
  assert.doesNotMatch(greps[0].content[0].text, /return 'B'/);
  assert.match(greps[1].content[0].text, /return 'B'/);

  setActiveClientId(a.clientId);
  let body;
  await toolPost(Readable.from([JSON.stringify({ type: "script-grep", clientId: b.clientId, query: "return" })]), {
    writeHead() {}, end(value) { body = JSON.parse(value); },
  });
  assert.match(body.result, /return 'B'/);
  assert.equal(getActiveClientId(), a.clientId);
  assert.equal(a.pendingHttpCommands.length + b.pendingHttpCommands.length, 0);
});

test("implicit dispatch goes to one client, never broadcasts", async () => {
  const a = roblox("A");
  assert.ok(SendArbitraryDataToClient("execute", { source: "single" }));
  assert.equal((await nextCommand(a)).source, "single");
  const b = roblox("B");
  SendArbitraryDataToClient("execute", { source: "one only" });
  assert.equal(a.pendingHttpCommands.length + b.pendingHttpCommands.length, 1);
});

test("explicit HTTP targets win over a connected WebSocket client, including RemoteSpy", async (t) => {
  const http = roblox("HTTP"), ws = gameSocket(), client = await session(t);
  const wsId = registerClient({ username: "WS", userId: 2, placeId: 2, jobId: "ws", placeName: "WS", transport: "ws", ws });
  await call(client, "set-active-client", { clientId: wsId });
  const pending = call(client, "remote-spy", { operation: "list", clientId: http.clientId });
  const command = await nextCommand(http);
  assert.equal(command.type, "remote-spy");
  assert.equal(command.direction, "Both");
  assert.equal(command.clientId, undefined, "routing metadata must not leak into the Roblox payload");
  assert.equal(ws.messages.length, 0);
  settleRequest({ id: command.id, output: "HTTP remotes" });
  assert.ok((await pending).content[0].text.includes(http.clientId));
  assert.equal((await call(client, "remote-spy", { operation: "block", clientId: http.clientId })).isError, true);
  assert.equal(http.pendingHttpCommands.length, 0);
  const executed = call(client, "execute", { code: "WS default" });
  for (let i = 0; i < 200 && ws.messages.length < 1; i++) await delay(5);
  assert.match(ws.messages.at(-1).source, /WS default/);
  settleRequest({ id: ws.messages.at(-1).id, output: "finished" });
  await executed;
});

test("a waiting call ends at once when its client leaves or connects anew", async (t) => {
  const client = await session(t);
  for (const leave of [
    ({ id, ws }) => detachClientSocket(id, ws),
    ({ id }) => unregisterClient(id),
    () => robloxSocket("A", "same-session"),
  ]) {
    const game = robloxSocket("A", "same-session");
    const started = Date.now();
    const probe = call(client, "get-data-by-code", { code: "return 1", timeout: 5000 });
    const teleport = call(client, "execute", { code: "teleport()" });
    for (let i = 0; i < 200 && game.ws.messages.length < 2; i++) await delay(5);
    assert.equal(game.ws.messages.length, 2);
    leave(game);
    const [data, executed] = await Promise.all([probe, teleport]);
    assert.ok(Date.now() - started < 1000, "must not wait for the timeout");
    assert.equal(data.isError, true);
    assert.match(data.content[0].text, /left the place, closed or lost the connection/);
    assert.ok(!executed.isError, "code that changes the place is not a failure");
    assert.match(executed.content[0].text, /was sent, but the client left/);
    resetRegistry();
  }
});

test("a session follows its account to the next place and never moves to another account", async (t) => {
  const client = await session(t);
  const lobby = roblox("Alice", "Lobby"), other = roblox("Bob");
  await call(client, "set-active-client", { clientId: lobby.clientId });
  unregisterClient(lobby.clientId);
  const refused = await call(client, "execute", { code: "must not reach Bob" });
  assert.equal(refused.isError, true);
  assert.match(refused.content[0].text, /Bob/, "the error lists who is connected");
  assert.equal(other.pendingHttpCommands.length, 0);

  const game = roblox("Alice", "Game");
  assert.match(await answer(game, call(client, "get-game-info"), "in the game"), /in the game/);
  assert.equal(other.pendingHttpCommands.length, 0);
});

test("a session that never chose a client keeps the account it started with", async (t) => {
  const client = await session(t);
  const alice = roblox("Alice");
  await answer(alice, call(client, "get-game-info"), "alice");
  const bob = roblox("Bob");
  assert.match(await answer(alice, call(client, "get-game-info"), "still alice"), /still alice/);
  unregisterClient(alice.clientId);
  assert.match(await answer(bob, call(client, "get-game-info"), "only bob is left"), /only bob is left/);

  const fresh = await session(t);
  roblox("Carol");
  const unclear = await call(fresh, "execute", { code: "for whom?" });
  assert.equal(unclear.isError, true);
  assert.match(unclear.content[0].text, /Bob[\s\S]*Carol/);
});

test("wait-for-client continues with the next client of the same account", async (t) => {
  const client = await session(t);
  const lobby = roblox("Alice", "Lobby");
  await answer(lobby, call(client, "get-game-info"), "lobby");
  roblox("Bob");
  const waiting = call(client, "wait-for-client", { timeoutSeconds: 5 });
  await delay(300);
  unregisterClient(lobby.clientId);
  const game = roblox("Alice", "Game");
  assert.match((await waiting).content[0].text, new RegExp(`Connected after [01] s:[\\s\\S]*\\* ${game.clientId}`));
  assert.match(await answer(game, call(client, "get-game-info"), "game"), /game/);

  assert.equal((await call(client, "wait-for-client", { open: true })).isError, true);
  const late = await call(client, "wait-for-client", { timeoutSeconds: 1 });
  assert.equal(late.isError, true);
  assert.match(late.content[0].text, /No new client within 1 s[\s\S]*Alice/);
});

test("results name their client only when that is news", async (t) => {
  const client = await session(t);
  const alice = roblox("Alice", "Lobby");
  assert.match(await answer(alice, call(client, "get-game-info"), "1"), /^\[client=/);
  assert.equal(await answer(alice, call(client, "get-game-info"), "2"), "2");
  unregisterClient(alice.clientId);
  const game = roblox("Alice", "Game");
  assert.match(await answer(game, call(client, "get-game-info"), "3"), /^\[client=\S+ place=Game /);
  roblox("Bob");
  assert.match(await answer(game, call(client, "get-game-info"), "4"), /^\[client=/);
});

test("a call right after the start of the core waits for the game to connect again", async (t) => {
  const client = await session(t);
  t.mock.timers.enable({ apis: ["Date"], now: serverStartTime + 100 });
  const pending = call(client, "get-game-info");
  await delay(150);
  assert.match(await answer(roblox("Alice"), pending, "back"), /back$/);
});

test("without a client the error says who left and how long ago", async (t) => {
  const client = await session(t);
  t.mock.timers.enable({ apis: ["Date"], now: serverStartTime + 60_000 });
  assert.match((await call(client, "execute", { code: "x" })).content[0].text, /No Roblox client is connected/);
  const game = robloxSocket("Alice", "gone");
  detachClientSocket(game.id, game.ws);
  assert.match((await call(client, "execute", { code: "x" })).content[0].text, /Alice left "Alice" \d+ s ago/);
});

test("wait-for-client rejoins from the client of the session, unless the game refuses", async (t) => {
  assert.match((await call(await session(t), "wait-for-client", { rejoin: true })).content[0].text, /open=true/);
  const alice = roblox("Alice"), client = await session(t);
  const refused = call(client, "wait-for-client", { rejoin: true });
  settleRequest({ id: (await nextCommand(alice)).id, error: "Roblox shows a kick" });
  assert.equal((await refused).isError, true);
  assert.match((await refused).content[0].text, /^Not rejoined: Roblox shows a kick/);

  const pending = call(client, "wait-for-client", { rejoin: true, timeoutSeconds: 5 });
  const command = await nextCommand(alice);
  assert.equal(command.type, "rejoin");
  settleRequest({ id: command.id, output: '"Lost connection" (DisconnectConnectionLost)' });
  await delay(400);
  const back = roblox("Alice", "Server 2");
  const result = await pending;
  assert.match(result.content[0].text, /^Rejoining after "Lost connection".*Connected after/s);
  assert.match(result.content[0].text, new RegExp(`\\* ${back.clientId}`));
});

test("record sends its options and shows the timeline as it is", async (t) => {
  const alice = roblox("Alice"), client = await session(t);
  const pending = call(client, "record", { operation: "start", code: "return {}", remotes: "" });
  const command = await nextCommand(alice);
  assert.deepEqual([command.type, command.operation, command.source, command.remotes, command.intervalSeconds], ["record", "start", "return {}", "", 0.2]);
  settleRequest({ id: command.id, output: "Recording for 0 s: 0 events." });
  assert.match((await pending).content[0].text, /Recording for 0 s: 0 events\.$/);
});

test("results show printed lines and the message on the screen of the game", async (t) => {
  const alice = roblox("Alice"), client = await session(t);
  const settle = async (name, args, response) => {
    const pending = call(client, name, args);
    const command = await nextCommand(alice);
    settleRequest({ id: command.id, ...response });
    const result = await pending;
    return { command, isError: result.isError === true, text: result.content[0].text };
  };
  await settle("get-game-info", {}, { output: "stamp" });

  const code = "--!native\nprint(1)";
  const executed = await settle("execute", { code, threadContext: 2 }, { output: "finished", printed: "1\nround over" });
  assert.equal(executed.command.source, code, "code is sent as it was written, so directives and line numbers stay right");
  assert.equal(executed.command.threadContext, 2);
  assert.match(executed.text, /^Code finished.*\nPrinted:\n1\nround over$/s);

  const failed = await settle("execute", { code }, { output: "failed", error: "mcp:2: broken", printed: "before", gameError: "You were kicked" });
  assert.ok(failed.isError);
  assert.equal(failed.text, "[Roblox shows: You were kicked]\nCode failed: mcp:2: broken\nPrinted:\nbefore");

  const probed = await settle("get-data-by-code", { code: "return 5" }, { output: "5", printed: "seen", gameError: "Lost connection" });
  assert.equal(probed.command.source, "return 5");
  assert.equal(probed.text, "[Roblox shows: Lost connection]\n5\nPrinted:\nseen");
  const refused = await settle("get-data-by-code", { code: "return x.y" }, { error: "mcp:1: attempt to index nil", gameError: "Lost connection" });
  assert.ok(refused.isError);
  assert.match(refused.text, /^\[Roblox shows: Lost connection\]\nFailed to get data by code: mcp:1/);
});

test("a script is fetched by its path and cut to lines here", async (t) => {
  const alice = roblox("Alice"), client = await session(t);
  const read = async (args, response) => {
    const pending = call(client, "get-script-content", args);
    const command = await nextCommand(alice);
    settleRequest({ id: command.id, ...response });
    return { command, text: (await pending).content[0].text };
  };
  const source = "one\ntwo\nthree\nfour";
  const byPath = await read({ scriptPath: "Workspace.My Script", startLine: 2, maxLines: 2 }, { output: source });
  assert.equal(byPath.command.path, "Workspace.My Script");
  assert.match(byPath.text, /-- Lines 2-3 of 4\ntwo\nthree\n-- Output truncated to 2 lines\. Rerun with startLine=4/);
  const byCode = await read({ scriptGetterSource: "return script" }, { output: source });
  assert.equal(byCode.command.source, "return script");
  assert.match(byCode.text, /-- Lines 1-4 of 4\none\ntwo\nthree\nfour$/);
});

test("a script is loaded by itself in every new place of its game, once", async (t) => {
  const directory = fs.mkdtempSync(path.join(os.tmpdir(), "roblox-mcp-auto-"));
  t.after(() => fs.rmSync(directory, { recursive: true, force: true }));
  process.env.ROBLOX_MCP_AUTO_LOAD_PATH = path.join(directory, "auto-load.json");
  t.after(() => { delete process.env.ROBLOX_MCP_AUTO_LOAD_PATH; });
  const file = path.join(directory, "Farm.lua");
  fs.writeFileSync(file, "print(1)\nprint(2)");
  const join = (place, gameId) => {
    const id = registerClient({ username: "Alice", userId: 1, placeId: place, gameId, jobId: "j", placeName: "P", transport: "http" });
    return { client: getClientById(id), loaded: autoLoad(id) };
  };

  const lobby = join(1, 77), client = await session(t);
  await lobby.loaded;
  assert.equal(lobby.client.pendingHttpCommands.length, 0);
  assert.equal((await call(client, "auto-load", { operation: "set", filePath: path.join(directory, "None.lua") })).isError, true);
  const set = await call(client, "auto-load", { operation: "set", filePath: file, setupCode: "print('setup')" });
  assert.match(set.content[0].text, /Game 77: .*Farm\.lua/);
  unregisterClient(lobby.client.clientId);

  fs.writeFileSync(file, "print(3)\nprint(4)");
  const match = join(2, 77);
  const first = await nextCommand(match.client);
  assert.equal(first.type, "execute");
  assert.match(first.source, /^if getgenv\(\)\.MCP_AutoLoad then .*print\(3\)\nprint\(4\)$/s, "the newest file, with its line numbers");
  settleRequest({ id: first.id, output: "finished" });
  const second = await nextCommand(match.client);
  assert.match(second.source, /print\('setup'\)/);
  settleRequest({ id: second.id, output: "finished" });
  await match.loaded;
  assert.match((await call(client, "auto-load", { operation: "list" })).content[0].text, /Farm\.lua[\s\S]*finished/);

  const other = join(3, 78);
  await other.loaded;
  assert.equal(other.client.pendingHttpCommands.length, 0, "another game gets nothing");
  await call(client, "auto-load", { operation: "remove", gameId: 77 });
  const later = join(4, 77);
  await later.loaded;
  assert.equal(later.client.pendingHttpCommands.length, 0);
});

test("a script that was loaded in the place already gets no second setup", async (t) => {
  const directory = fs.mkdtempSync(path.join(os.tmpdir(), "roblox-mcp-auto-"));
  t.after(() => { fs.rmSync(directory, { recursive: true, force: true }); delete process.env.ROBLOX_MCP_AUTO_LOAD_PATH; });
  process.env.ROBLOX_MCP_AUTO_LOAD_PATH = path.join(directory, "auto-load.json");
  const file = path.join(directory, "Farm.lua");
  fs.writeFileSync(file, "print(1)");
  fs.writeFileSync(process.env.ROBLOX_MCP_AUTO_LOAD_PATH, JSON.stringify([{ gameId: 77, filePath: file, setupCode: "x()" }]));
  const id = registerClient({ username: "Alice", userId: 1, placeId: 1, gameId: 77, jobId: "j", placeName: "P", transport: "http" });
  const loaded = autoLoad(id);
  settleRequest({ id: (await nextCommand(getClientById(id))).id, output: "finished", printed: "MCP_AutoLoad: already loaded" });
  await loaded;
  assert.equal(getClientById(id).pendingHttpCommands.length, 0);
});

test("list-clients says how long ago the player touched the controls", async (t) => {
  const alice = roblox("Alice"), client = await session(t);
  const listed = call(client, "list-clients");
  const command = await nextCommand(alice);
  assert.equal(command.type, "activity");
  settleRequest({ id: command.id, output: "4" });
  assert.match((await listed).content[0].text, /Alice.*player active 4 s ago/);
});

test("test-feature sends the flags and waits as long as the test", async (t) => {
  const alice = roblox("Alice"), client = await session(t);
  const pending = call(client, "test-feature", { flags: { "Auto Farm": true }, seconds: 5, remotes: "Hit" });
  const command = await nextCommand(alice);
  assert.deepEqual([command.type, command.operation, command.flags, command.seconds, command.keep], ["record", "test", { "Auto Farm": true }, 5, false]);
  settleRequest({ id: command.id, output: "Stopped after 5 s: 0 events." });
  assert.match((await pending).content[0].text, /Stopped after 5 s/);
});

test("the end of the last log tells a close from a crash and a lost connection", () => {
  assert.match(describeLogEnd("a\n[FLog::SingleSurfaceApp] shutDown: (stage:LuaApp).\nRenderView destroyed[2] appExiting:true\n"), /closed normally/);
  assert.match(describeLogEnd("Sending disconnect with reason: 285\nmore\n"), /without closing down/);
  assert.match(describeLogEnd("Sending disconnect with reason: 277\nRenderView destroyed[2] appExiting:true"), /lost the connection.*closed normally/s);
  assert.match(describeLogEnd("Sending disconnect with reason: 267\n"), /kicked/);
  assert.match(describeLogEnd("Sending disconnect with reason: 277\nSending disconnect with reason: 285\n"), /^(?!.*lost the connection)/s);
});
