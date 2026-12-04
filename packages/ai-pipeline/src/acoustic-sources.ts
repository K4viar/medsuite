import type { EvidenceRef } from "@medsuite/contracts/primitives/provenance";
import {
  acousticReviewInstructions,
  applyAcousticNoteReview,
  reviewedTurnText,
  validateAcousticReview,
  serializeAcousticTurn,
  type AcousticTurn,
} from "./acoustic-review";

export interface ScoreSource extends AcousticTurn {
  readonly sourceKind: EvidenceRef["sourceKind"];
  readonly sourceId: string;
  readonly timestampMs?: number;
}

export function acousticSources(sources: readonly ScoreSource[]) {
  return {
    turns: sources.filter(
      (source) => source.sourceKind === "audio_transcript" && source.uncertainties?.length,
    ),
    manualNotes: sources
      .filter(({ sourceKind }) => sourceKind === "manual_note" || sourceKind === "clinician_input")
      .map(({ text }) => text),
  };
}

export function sourcesWithDoctorNotes(sources: readonly ScoreSource[]) {
  const acoustic = acousticSources(sources);
  if (!acoustic.turns.length) return sources;
  const review = validateAcousticReview({ ...acoustic, targets: [] });
  return sources.map((source) => applyAcousticNoteReview(source, review));
}

export const routingSourceText = (source: ScoreSource) =>
  source.sourceKind === "audio_transcript" ? reviewedTurnText(source) : source.text;

export function formatModelSources(sources: readonly ScoreSource[]) {
  const notes = sources
    .map(
      (source, index) =>
        `Fonte ${index} (${source.sourceKind}): ${source.sourceKind === "audio_transcript" ? serializeAcousticTurn(source) : source.text}`,
    )
    .join("\n");
  return sources.some((source) => source.uncertainties?.length)
    ? `${acousticReviewInstructions}\n${notes}`
    : notes;
}
