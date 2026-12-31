import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import { writeJsonAtomic } from "../shared/atomic-json.js";
import { SendArbitraryDataToClient } from "./handlers/shared/communication.js";
import { waitForResponse } from "./handlers/shared/pending-requests.js";
import { getClientById } from "./handlers/shared/registry.js";
import type { RobloxResponse } from "./types.js";

export interface AutoLoadEntry {
  gameId: number;
  filePath: string;
  /** Runs after the script. */
  setupCode?: string;
}

const LOAD_SECONDS = 60;
const ALREADY_LOADED = "MCP_AutoLoad: already loaded";
// In front of the first line, so that the line numbers of the script stay right.
const GUARD = `if getgenv().MCP_AutoLoad then return print("${ALREADY_LOADED}") end getgenv().MCP_AutoLoad = true `;
const lastResults = new Map<number, string>();

const settingsPath = (): string =>
  process.env.ROBLOX_MCP_AUTO_LOAD_PATH ?? path.join(os.homedir(), ".roblox-mcp", "auto-load.json");

export function readAutoLoad(): AutoLoadEntry[] {
  if (!fs.existsSync(settingsPath())) return [];
  return JSON.parse(fs.readFileSync(settingsPath(), "utf8")) as AutoLoadEntry[];
}

export async function setAutoLoad(gameId: number, entry?: AutoLoadEntry): Promise<void> {
  const others = readAutoLoad().filter((other) => other.gameId !== gameId);
  await writeJsonAtomic(settingsPath(), entry ? [...others, entry] : others);
  lastResults.delete(gameId);
}

export function describeAutoLoad(): string {
  const entries = readAutoLoad();
  if (entries.length === 0) return "No script is loaded by itself.";
  return entries
    .map((entry) =>
      `Game ${entry.gameId}: ${entry.filePath}${entry.setupCode ? ", then setup code" : ""}. Last: ${lastResults.get(entry.gameId) ?? "not yet since the server started"}`)
    .join("\n");
}

function outcome(response: RobloxResponse): string {
  if (response.clientLeft) return "the client left first";
  if (response.timedOut) return "no answer";
  return response.error === undefined ? response.output ?? "no answer" : `failed: ${response.error}`;
}

/** Runs the script that is set for the game of a client that just registered. A place that has it already is left alone. */
export async function autoLoad(clientId: string): Promise<void> {
  const client = getClientById(clientId);
  if (!client?.gameId) return;
  const { gameId, placeName } = client;
  const note = (text: string) => {
    lastResults.set(gameId, `${new Date().toLocaleTimeString("en-GB")} in "${placeName}": ${text}`);
    console.error(`[AutoLoad] ${text}`);
  };
  try {
    const entry = readAutoLoad().find((candidate) => candidate.gameId === gameId);
    if (!entry) return;
    const run = async (source: string, label: string) => {
      const id = SendArbitraryDataToClient("execute", { source, threadContext: 8, label, waitSeconds: LOAD_SECONDS }, undefined, clientId);
      return id === null ? { id: "", clientLeft: true } : waitForResponse(id, (LOAD_SECONDS + 5) * 1000);
    };
    const loaded: RobloxResponse = await run(GUARD + fs.readFileSync(entry.filePath, "utf8"), entry.filePath);
    if (loaded.printed?.includes(ALREADY_LOADED)) return;
    let text = `script ${outcome(loaded)}`;
    if (entry.setupCode && loaded.error === undefined) text += `, setup ${outcome(await run(entry.setupCode, "auto-load setup"))}`;
    note(text);
  } catch (error) {
    note(`failed: ${(error as Error).message}`);
  }
}
