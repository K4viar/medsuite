export type ConnectionStatus =
  | "idle"
  | "resolving"
  | "connecting"
  | "connected"
  | "reconnecting"
  | "offline"
  | "auth-error"
  | "server-error";

export interface ConnectionProfile {
  id: string;
  environmentId: string;
  endpointId: string;
  label: string;
  httpBaseUrl: string;
  wsBaseUrl: string;
  lastConnectedAt?: string;
}
