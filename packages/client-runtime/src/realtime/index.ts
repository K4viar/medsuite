export * from "./encounter";
export {
  isPeerRecording,
  isRemoteMicrophonePeer,
  summarizeEncounterPeers,
} from "./encounter-state";
export {
  encounterTranscriptTimeline,
  initialTranscriptFeed,
  updateTranscriptFeed,
  type TranscriptFeed,
} from "./transcripts";
export type { PcmAudioStatus, PcmAudioStreamSender } from "./pcm";
export type { PresenceDetails, RoomPresence } from "@medsuite/realtime-sync/browser";
export type { AudioStreamConfig } from "@medsuite/contracts/realtime/audio-stream";
export { readYjsNote } from "@medsuite/realtime-sync/browser";
