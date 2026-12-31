import type { McpServer } from "@modelcontextprotocol/sdk/server/mcp.js";
import registerSetActiveClient from "./impl/clients/set-active-client.js";
import registerListClients from "./impl/clients/list-clients.js";
import registerWaitForClient from "./impl/clients/wait-for-client.js";

import registerExecute from "./impl/execution/execute.js";
import registerExecuteFile from "./impl/execution/execute-file.js";
import registerAutoLoad from "./impl/execution/auto-load.js";

import registerGetScriptContent from "./impl/inspection/get-script-content.js";
import registerGetDataByCode from "./impl/inspection/get-data-by-code.js";
import registerWaitForCondition from "./impl/inspection/wait-for-condition.js";
import registerRecord from "./impl/inspection/record.js";
import registerTestFeature from "./impl/inspection/test-feature.js";
import registerGetConsoleOutput from "./impl/inspection/get-console-output.js";
import registerSearchInstances from "./impl/inspection/search-instances.js";
import registerScriptGrep from "./impl/inspection/script-grep.js";
import registerGetGameInfo from "./impl/inspection/get-game-info.js";
import registerGetDescendantsTree from "./impl/inspection/get-descendants-tree.js";

import registerRemoteSpy from "./impl/remote-spy/remote-spy.js";

import registerTypeTextBox from "./impl/gui/type-text-box.js";
import registerClickButton from "./impl/gui/click-button.js";

import registerMouse from "./impl/control/mouse.js";
import registerKeyboard from "./impl/control/keyboard.js";
import registerMoveCharacter from "./impl/control/move-character.js";
import registerInteract from "./impl/control/interact.js";
import registerCamera from "./impl/control/camera.js";
import registerInspectInstance from "./impl/control/inspect-instance.js";

import registerScreenshotWindow from "./impl/windows/screenshot-window.js";
import registerListRobloxWindows from "./impl/windows/list-roblox-windows.js";

export function registerAllTools(server: McpServer): void {
  registerSetActiveClient(server);

  registerListClients(server);
  registerWaitForClient(server);

  registerExecute(server);
  registerExecuteFile(server);
  registerAutoLoad(server);

  registerGetScriptContent(server);
  registerGetDataByCode(server);
  registerWaitForCondition(server);
  registerRecord(server);
  registerTestFeature(server);
  registerGetConsoleOutput(server);
  registerSearchInstances(server);
  registerScriptGrep(server);
  registerGetGameInfo(server);
  registerGetDescendantsTree(server);

  registerRemoteSpy(server);

  registerTypeTextBox(server);
  registerClickButton(server);

  registerMouse(server);
  registerKeyboard(server);
  registerMoveCharacter(server);
  registerInteract(server);
  registerCamera(server);
  registerInspectInstance(server);

  registerScreenshotWindow(server);
  registerListRobloxWindows(server);
}
