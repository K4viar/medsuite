import { Schema } from "effect";
import { Fraction, NonNegativeNumber } from "../primitives/clinical-units";
import { withFieldDefault } from "../schema";
import { isoDateTimeSchema } from "../shared";
import defaults from "./funnel1-defaults.json";

const count = Schema.Int.check(Schema.isGreaterThanOrEqualTo(0));
const positiveCount = Schema.Int.check(Schema.isGreaterThan(0));
const uncertaintyId = Schema.NonEmptyString.check(Schema.isMaxLength(256));
const text = Schema.String.check(Schema.isMaxLength(8000));

export const Funnel1Config = Schema.Struct({
  beamSize: withFieldDefault(positiveCount, () => defaults.beamSize),
  dTie: withFieldDefault(NonNegativeNumber, () => defaults.dTie),
  dWide: withFieldDefault(NonNegativeNumber, () => defaults.dWide),
  confThreshold: withFieldDefault(Fraction, () => defaults.confThreshold),
  dGap: withFieldDefault(NonNegativeNumber, () => defaults.dGap),
  collapseConfThreshold: withFieldDefault(Fraction, () => defaults.collapseConfThreshold),
});
export type Funnel1Config = typeof Funnel1Config.Type;
export const defaultFunnel1Config = Schema.decodeUnknownSync(Funnel1Config)({});

const alternative = Schema.Struct({
  text,
  supportCount: positiveCount,
  beamSize: positiveCount,
  deltaScore: NonNegativeNumber,
}).check(Schema.makeFilter(({ supportCount, beamSize }) => supportCount <= beamSize));

export const AcousticUncertaintyStatus = Schema.Literals([
  "open",
  "resolved_by_note",
  "confirmed_original",
  "replaced_with_alternative",
  "edited_manual",
  "dismissed",
]);
export const AcousticUncertainty = Schema.Struct({
  id: uncertaintyId,
  kind: Schema.Literals(["substitution", "insertion", "deletion", "low_confidence"]),
  surfaceText: text,
  alternatives: Schema.Array(alternative),
  wordConfidence: Schema.NullOr(Fraction).annotate({
    description: "Medida acústica não calibrada da palavra no primeiro candidato.",
  }),
  neighborConfidence: Schema.optionalKey(
    Schema.NullOr(Fraction).annotate({
      description: "Menor confiança das palavras vizinhas disponíveis quando há uma lacuna.",
    }),
  ),
  triggerReasons: Schema.NonEmptyArray(
    Schema.Literals([
      "tight_beam_tie",
      "beam_with_hesitation",
      "gap_candidate",
      "low_confidence_collapse",
    ]),
  ),
  startMs: count,
  endMs: count,
  startChar: Schema.optionalKey(
    count.annotate({
      description: "Início inclusivo em pontos de código Unicode no texto refinado.",
    }),
  ),
  endChar: Schema.optionalKey(
    count.annotate({ description: "Fim exclusivo em pontos de código Unicode no texto refinado." }),
  ),
  status: Schema.optionalKey(AcousticUncertaintyStatus),
  chosenText: Schema.optionalKey(text),
  noteScope: Schema.optionalKey(Schema.Literal("clause")),
  resolvedAt: Schema.optionalKey(isoDateTimeSchema),
  promoted: Schema.optionalKey(Schema.Boolean),
  reviewTimeMs: Schema.optionalKey(count),
}).check(
  Schema.makeFilter(({ startMs, endMs }) => endMs >= startMs),
  Schema.makeFilter(
    ({ noteScope, status, chosenText }) =>
      noteScope === undefined || (status === "resolved_by_note" && Boolean(chosenText?.trim())),
  ),
  Schema.makeFilter(({ startChar, endChar, surfaceText }) =>
    startChar === undefined
      ? endChar === undefined
      : endChar === startChar + Array.from(surfaceText).length,
  ),
  Schema.makeFilter(({ kind, surfaceText, wordConfidence, neighborConfidence }) =>
    kind === "deletion"
      ? surfaceText === "" && wordConfidence === null
      : surfaceText.length > 0 && neighborConfidence === undefined,
  ),
);
export type AcousticUncertainty = typeof AcousticUncertainty.Type;

export const PendingReviewItem = Schema.Struct({
  uncertaintyId,
  targetDomain: Schema.Literals(["anamnesis", "medcalc", "prescription"]),
  targetPath: Schema.NonEmptyString.check(Schema.isMaxLength(512)),
  clinicalImpact: Schema.Literals(["high", "medium"]),
  reason: Schema.NonEmptyString.check(Schema.isMaxLength(2000)),
});
export type PendingReviewItem = typeof PendingReviewItem.Type;

export const pendingAudioReview = Schema.optionalKey(Schema.Array(PendingReviewItem));
export const acousticProposalReviewFields = {
  pendingReview: pendingAudioReview,
  resolvedByDoctorNoteIds: Schema.optionalKey(Schema.Array(uncertaintyId)),
};

export const AudioReviewTelemetry = Schema.Struct({
  funnel1Count: count,
  funnel2PromotedCount: count,
  resolvedByNoteCount: count,
  confirmedOriginalCount: count,
  replacedCount: count,
  editedCount: count,
  dismissedCount: count,
  avgReviewTimeMs: NonNegativeNumber,
});
export type AudioReviewTelemetry = typeof AudioReviewTelemetry.Type;
