import {
  getActiveClientId,
  resolveTargetClient,
} from "../../../bridge/handlers/shared/registry.js";
import {
  getScriptSourceIndex,
  type ScriptSourceIndex,
  type StoredScriptSource,
} from "../../../bridge/handlers/shared/script-source-store.js";
import { ensureScriptMapping } from "../../../bridge/handlers/shared/script-mapping.js";
import { toolTextResponse, type ToolTextResponse } from "../../factory.js";
import { noClientError } from "../../errors.js";

export const DEFAULT_SCRIPT_MAX_LINES = 80;
const HARD_SCRIPT_MAX_LINES = 2000;

function normalizeMaxLines(maxLines: number): number {
  if (!Number.isFinite(maxLines)) return DEFAULT_SCRIPT_MAX_LINES;
  return Math.min(HARD_SCRIPT_MAX_LINES, Math.max(1, Math.floor(maxLines)));
}

export function formatSourceRange(
  source: string,
  startLine?: number,
  endLine?: number,
  maxLines: number = DEFAULT_SCRIPT_MAX_LINES
): string {
  const lines = source.split(/\r?\n/);
  const totalLines = lines.length;
  const lineBudget = normalizeMaxLines(maxLines);
  const start =
    startLine === undefined
      ? 1
      : Math.max(1, Math.min(Math.floor(startLine), totalLines));
  const requestedEnd =
    endLine === undefined
      ? totalLines
      : Math.max(start, Math.min(Math.floor(endLine), totalLines));
  const end = Math.min(requestedEnd, start + lineBudget - 1);
  const truncated = end < requestedEnd;
  const header = `-- Lines ${start}-${end} of ${totalLines}`;
  const footer = truncated
    ? `\n-- Output truncated to ${lineBudget} lines. Rerun with startLine=${end + 1} or a tighter range to continue.`
    : "";

  return `${header}\n${lines.slice(start - 1, end).join("\n")}${footer}`;
}

export type ScriptSearchDocument = StoredScriptSource;
export type ScriptSearchIndex = ScriptSourceIndex;

export type ScriptSearchIndexResult =
  | { ok: true; index: ScriptSearchIndex }
  | { ok: false; response: ToolTextResponse };

export async function fetchScriptSearchIndex(
  options: { allowIncomplete?: boolean; startMapping?: boolean } = {}
): Promise<ScriptSearchIndexResult> {
  const target = resolveTargetClient(getActiveClientId());
  if (!target) return { ok: false, response: await noClientError() };

  if (options.startMapping !== false) await ensureScriptMapping(target);

  const index = getScriptSourceIndex({
    clientId: target.clientId,
    placeId: target.placeId,
    jobId: target.jobId,
  });

  if (!options.allowIncomplete && !index.hasFinishedMapping) {
    return {
      ok: false,
      response: toolTextResponse(
        "The MCP server is still receiving script sources from the Roblox client " +
          `(${index.processedSources}/${index.sourcesToMap} processed, ${index.mappedSources} uploaded). Please try again later.`,
        {},
        true
      ),
    };
  }

  if (index.scripts.length === 0) {
    return {
      ok: false,
      response: toolTextResponse(
        "No script sources have been received from the Roblox client yet.",
        {},
        true
      ),
    };
  }

  return { ok: true, index };
}
