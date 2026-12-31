import { execFile } from "node:child_process";
import fs from "node:fs";
import path from "node:path";
import { promisify } from "node:util";

const LOG_DIRECTORY = path.join(process.env.LOCALAPPDATA ?? "", "Roblox", "logs");
const TAIL_BYTES = 256 * 1024;
/** A start that only hands over to a running Roblox leaves a log of about 1 KB. */
const SMALLEST_LOG_BYTES = 10 * 1024;
/** Codes of Enum.ConnectionError. 285 is every normal leave, also to another place. */
const REASONS: Record<string, string> = {
  "267": "The game kicked the player.",
  "277": "It lost the connection to the game.",
  "278": "The player was idle for 20 minutes.",
};

export function describeLogEnd(text: string): string {
  const code = [...text.matchAll(/disconnect with reason: (\d+)/gi)].at(-1)?.[1];
  const reason = code && code !== "285" ? `${REASONS[code] ?? `It was disconnected with code ${code}.`} ` : "";
  const closed = /appExiting:true|SingleSurfaceApp\] shutDown/.test(text);
  return reason + (closed
    ? "Roblox was closed normally, as by the user."
    : "Roblox ended without closing down: it crashed, or it was ended from outside.");
}

function readTail(file: string, size: number): string {
  const handle = fs.openSync(file, "r");
  try {
    const length = Math.min(size, TAIL_BYTES);
    const buffer = Buffer.alloc(length);
    fs.readSync(handle, buffer, 0, length, size - length);
    return buffer.toString("utf8");
  } finally {
    fs.closeSync(handle);
  }
}

/** Why no game is connected, as far as Windows and the log of Roblox can tell; empty when they cannot. */
export async function describeRobloxEnd(): Promise<string> {
  if (process.platform !== "win32") return "";
  try {
    const { stdout } = await promisify(execFile)("tasklist.exe", ["/FI", "IMAGENAME eq RobloxPlayerBeta.exe", "/FO", "CSV", "/NH"], { windowsHide: true });
    if (stdout.includes("RobloxPlayerBeta.exe")) return "Roblox is still running.";
    const newest = fs.readdirSync(LOG_DIRECTORY)
      .filter((name) => /_Player_\w+_last\.log$/.test(name) && !name.includes("CrashHandler"))
      .map((name) => ({ file: path.join(LOG_DIRECTORY, name), stat: fs.statSync(path.join(LOG_DIRECTORY, name)) }))
      .filter(({ stat }) => stat.size >= SMALLEST_LOG_BYTES)
      .sort((left, right) => right.stat.mtimeMs - left.stat.mtimeMs)[0];
    if (!newest) return "";
    const ended = new Date(newest.stat.mtimeMs).toLocaleTimeString("en-GB");
    return `${describeLogEnd(readTail(newest.file, newest.stat.size))} That was at ${ended}.`;
  } catch {
    return "";
  }
}
