import {
  AcceptedEncounterScore as AcceptedScoreFactSchema,
  EncounterLabResult as LabResultSchema,
  EncounterTranscript as TranscriptFinalSchema,
} from "@medsuite/contracts/realtime/encounter-api";

export { TriStateField as TriStateFieldSchema } from "@medsuite/contracts/medcalc/extraction";
export { EvidenceRef as EvidenceRefSchema } from "@medsuite/contracts/primitives/provenance";
export { AcceptedScoreFactSchema, LabResultSchema, TranscriptFinalSchema };

export type AcceptedScoreFact = (typeof AcceptedScoreFactSchema)["Encoded"];
export type LabResult = (typeof LabResultSchema)["Encoded"];
export type TranscriptFinal = (typeof TranscriptFinalSchema)["Encoded"];
