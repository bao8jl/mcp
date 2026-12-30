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

export type ScriptSearchDocument = StoredScriptSource;
export type ScriptSearchIndex = ScriptSourceIndex;

export type ScriptSearchIndexResult =
  | { ok: true; index: ScriptSearchIndex }
  | { ok: false; response: ToolTextResponse };

export async function fetchScriptSearchIndex(
  options: { allowIncomplete?: boolean; startMapping?: boolean } = {}
): Promise<ScriptSearchIndexResult> {
  const target = resolveTargetClient(getActiveClientId());
  if (!target) return { ok: false, response: noClientError() };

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
