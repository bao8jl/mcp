import { execFile } from "node:child_process";
import fs from "node:fs";
import path from "node:path";
import { promisify } from "node:util";

const run = promisify(execFile);
const SHORTCUT = path.join(process.env.APPDATA ?? "", "Microsoft", "Windows", "Start Menu", "Programs", "Potassium.lnk");

/** The shell opens links and shortcuts with the program that Windows has for them. */
export async function openWithShell(target: string): Promise<void> {
  await run("cmd.exe", ["/c", "start", "", target], { windowsHide: true });
}

/** Starts Potassium unless it runs, and says what happened. Without it the game never connects. */
export async function ensureExecutor(image = "Potassium.exe", shortcut = SHORTCUT): Promise<string> {
  const { stdout } = await run("tasklist.exe", ["/FI", `IMAGENAME eq ${image}`, "/FO", "CSV", "/NH"], { windowsHide: true });
  if (stdout.toLowerCase().includes(`"${image.toLowerCase()}"`)) return "";
  if (!fs.existsSync(shortcut)) return `Potassium is not running and ${shortcut} is missing. `;
  await openWithShell(shortcut);
  return "Potassium was started. ";
}
