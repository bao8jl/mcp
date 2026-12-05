export interface ZedContextServerEntry {
  command: string;
  args: string[];
  env: Record<string, string>;
}

export function zedSettingsPaths(options?: {
  platform?: NodeJS.Platform;
  env?: NodeJS.ProcessEnv;
  homeDir?: string;
  exists?: (filePath: string) => boolean;
}): string[];
export function harnessReloadMessage(harnesses: ReadonlyArray<{ id: string; name: string }>): string;
export function zedContextServerEntry(serverConfig: { command: string; args: string[] }): ZedContextServerEntry;
export function upsertZedContextServer(source: string, serverName: string, entry: ZedContextServerEntry): string;
