import type { WebSocket } from "ws";

export interface RobloxClient {
  clientId: string;
  sessionId?: string;
  username: string;
  userId: number;
  placeId: number;
  /** Missing with an older connector. */
  gameId?: number;
  jobId: string;
  placeName: string;
  transport: "ws" | "http";
  ws?: WebSocket;
  connectedAt: number;
  lastHttpPoll: number;
  disconnectedAt?: number;
  pendingHttpCommands: string[];
  pendingPollResolve: ((commands: string[]) => void) | null;
}

export interface RobloxResponse {
  id: string;
  output?: string;
  error?: string;
  timedOut?: boolean;
  /** The client was gone before it could answer. */
  clientLeft?: boolean;
  /** What the code printed until it answered. */
  printed?: string;
  /** The message Roblox shows over the game, for example after a kick. */
  gameError?: string;
  [key: string]: unknown;
}
