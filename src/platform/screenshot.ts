import {
  captureWindowPNG,
  DEFAULT_SCREENSHOT_MAX_WIDTH,
  enumRobloxWindows,
  type RobloxWindowInfo,
  type ScreenshotResult,
} from "./windows-screenshot.js";

export { enumRobloxWindows };
export type { RobloxWindowInfo, ScreenshotResult };

export function isSupported(): boolean {
  return process.platform === "win32";
}

export async function performScreenshot(pid?: number, maxWidth?: number): Promise<ScreenshotResult> {
  const windows = await enumRobloxWindows();

  if (windows.length === 0) {
    return {
      error: "No visible Roblox windows found. Make sure Roblox is running and not minimized.",
    };
  }

  let targets = windows;
  if (pid !== undefined) {
    targets = windows.filter((w) => w.pid === pid);
    if (targets.length === 0) {
      return {
        error: `No Roblox window found for PID ${pid}. Available windows:\n` +
          windows.map((w) => `  PID ${w.pid} — "${w.title}"`).join("\n"),
      };
    }
  }

  if (targets.length > 1 && pid === undefined) {
    return { needsDisambiguation: true, windows: targets };
  }

  const target = targets[0]!;
  const width = Math.max(320, Math.min(Math.floor(maxWidth ?? 0) || DEFAULT_SCREENSHOT_MAX_WIDTH, 3840));
  const imageBase64 = await captureWindowPNG(target.hwnd, width);
  return { imageBase64, mimeType: "image/jpeg" };
}
