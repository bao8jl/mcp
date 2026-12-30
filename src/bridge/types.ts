import type { WebSocket } from "ws";

export interface RobloxClient {
  clientId: string;
  sessionId?: string;
  username: string;
  userId: number;
  placeId: number;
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
  [key: string]: unknown;
}
