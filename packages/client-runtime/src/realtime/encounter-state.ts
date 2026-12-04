import { Atom, type AtomRegistry } from "effect/reactivity";
import { accessScopeAtom } from "../authorization/access-scope";
import type { Lifecycle } from "../platform/lifecycle";
import {
  createEncounterRealtimeClient,
  type EncounterConnectionState,
  type EncounterRealtimeClient,
  type EncounterRealtimeOptions,
} from "./encounter";
import { initialTranscriptFeed, updateTranscriptFeed, type TranscriptFeed } from "./transcripts";

type Received<T> = T extends (handler: (event: infer E) => void) => unknown ? E : never;
type Presence = Received<EncounterRealtimeClient["onPresence"]>;
export type EncounterProposalEvent = Received<EncounterRealtimeClient["onProposal"]>;

export function isPeerRecording(peer: Presence): boolean {
  return (
    peer.status !== "disconnected" &&
    (peer.isRecordingAudio ||
      peer.recordingPhase === "starting" ||
      peer.recordingPhase === "recording" ||
      peer.recordingPhase === "stopping")
  );
}

export function isRemoteMicrophonePeer(peer: Presence): boolean {
  return (
    peer.status !== "disconnected" &&
    (peer.clientRole === "microphone" || peer.deviceKind === "mobile")
  );
}

export function summarizeEncounterPeers(peers: readonly Presence[]) {
  const active = peers.filter((peer) => peer.status !== "disconnected");
  const remoteMicrophones = active.filter(isRemoteMicrophonePeer);
  const remoteRecorder = active.find(isPeerRecording);
  return {
    peers: active,
    remoteMicrophones,
    remoteRecorder,
    recording: Boolean(remoteRecorder),
  };
}

interface EncounterState extends TranscriptFeed {
  readonly client: EncounterRealtimeClient | undefined;
  readonly connection: EncounterConnectionState;
  readonly hasSynced: boolean;
  readonly peers: Readonly<Record<number, Presence>>;
  readonly proposals: Readonly<Record<string, EncounterProposalEvent>>;
}

const initial: EncounterState = {
  client: undefined,
  connection: "idle",
  hasSynced: false,
  peers: {},
  ...initialTranscriptFeed,
  proposals: {},
};

export function makeEncounterState({
  registry,
  encounterId,
  patientId,
}: {
  registry: AtomRegistry.AtomRegistry;
  encounterId: string;
  patientId: string;
}) {
  const state = Atom.make(initial);
  const live = Atom.make((get) => {
    const { peers, ...snapshot } = get(state);
    return { ...snapshot, ...summarizeEncounterPeers(Object.values(peers)) };
  });

  function receiveProposal(event: EncounterProposalEvent) {
    const { proposal } = event;
    if (proposal.encounterId !== encounterId || proposal.patientId !== patientId) return;
    registry.update(state, (current) =>
      !current.client || Object.hasOwn(current.proposals, proposal.proposalId)
        ? current
        : {
            ...current,
            proposals: { ...current.proposals, [proposal.proposalId]: event },
          },
    );
  }

  function attach(
    options: Omit<EncounterRealtimeOptions, "encounterId" | "captureToken">,
    lifecycle: Lifecycle,
  ) {
    const room = createEncounterRealtimeClient({ ...options, encounterId });
    const unmount = registry.mount(state);
    const epoch = registry.get(accessScopeAtom).epoch;
    registry.set(state, { ...initial, client: room });
    const subscriptions = [
      room.onConnectionStateChange((connection) => {
        if (connection === "disposed") return;
        if (connection === "auth-error") {
          dispose();
          registry.set(state, { ...initial, connection });
          return;
        }
        registry.update(state, (current) =>
          connection === "connected"
            ? { ...current, connection, hasSynced: true }
            : { ...current, connection, peers: {}, interims: {} },
        );
      }),
      room.onPresence((peer) => {
        if (peer.clientId === room.doc.clientID) return;
        registry.update(state, (current) => {
          const peers = { ...current.peers };
          if (peer.status === "disconnected") delete peers[peer.clientId];
          else peers[peer.clientId] = peer;
          return { ...current, peers };
        });
      }),
      room.onTranscript((event) => {
        if (event.encounterId !== encounterId || event.patientId !== patientId) return;
        registry.update(state, (current) => updateTranscriptFeed(current, event));
      }),
      room.onProposal(receiveProposal),
      lifecycle.subscribe(publishPresence),
      registry.subscribe(accessScopeAtom, (scope) => {
        if (scope.epoch !== epoch) dispose();
      }),
    ];
    function publishPresence() {
      room.updatePresence({ status: lifecycle.isActive() ? "active" : "idle" });
    }
    let disposed = false;
    function dispose() {
      if (disposed) return;
      disposed = true;
      for (const unsubscribe of subscriptions) unsubscribe();
      room.dispose();
      registry.set(state, initial);
      unmount();
    }
    publishPresence();
    room.connect();
    return dispose;
  }

  return { live, attach, receiveProposal };
}
