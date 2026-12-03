import { Schema } from "effect";
import { clinicalInterpretationSchema } from "../../../../../shared/clinical/index";

export const gestCalcModeSchema = Schema.Literals(["DUM", "USG", "IG_MANUAL"]);
export type CalculationMode = typeof gestCalcModeSchema.Type;

const isoDatePattern = /^\d{4}-\d{2}-\d{2}$/u;
const isoDateTextSchema = Schema.Trim.check(
  Schema.isPattern(isoDatePattern, { message: "Data inválida." }),
).pipe(Schema.annotateEncoded({ pattern: isoDatePattern.source }));
const weeksSchema = Schema.Finite.check(Schema.isInt())
  .check(Schema.isGreaterThanOrEqualTo(0))
  .check(Schema.isLessThanOrEqualTo(45));
const daysSchema = Schema.Finite.check(Schema.isInt())
  .check(Schema.isGreaterThanOrEqualTo(0))
  .check(Schema.isLessThanOrEqualTo(6));

export const gestCalcInputSchema = Schema.Struct({
  mode: gestCalcModeSchema,
  dumDate: Schema.optional(Schema.NullOr(isoDateTextSchema)),
  usgDate: Schema.optional(Schema.NullOr(isoDateTextSchema)),
  usgWeeks: weeksSchema,
  usgDays: daysSchema,
  manualWeeks: weeksSchema,
  manualDays: daysSchema,
  isFirstUltrasound: Schema.NullOr(Schema.Boolean),
  referenceDate: isoDateTextSchema,
  projectionDate: Schema.optional(Schema.NullOr(Schema.String)),
});

export type GestCalcInput = typeof gestCalcInputSchema.Type;

export const gestCalcReferenceGaSchema = Schema.Struct({
  weeks: weeksSchema,
  days: daysSchema,
});

export const gestCalcCandidateSchema = Schema.Struct({
  gestationalAgeWeeks: weeksSchema,
  gestationalAgeDays: daysSchema,
  edd: Schema.String,
  method: gestCalcModeSchema,
  trimester: Schema.String,
  referenceDate: Schema.String,
  referenceGa: Schema.optional(gestCalcReferenceGaSchema),
});

export type GestCalcCandidate = typeof gestCalcCandidateSchema.Type;

export const gestCalcResultSchema = Schema.Struct({
  selectedMethod: gestCalcModeSchema,
  gestationalAgeWeeks: weeksSchema,
  gestationalAgeDays: daysSchema,
  edd: Schema.String,
  trimester: Schema.String,
  datingBasis: Schema.Literals(["dum", "usg", "manual"]),
  discrepancy: Schema.NullOr(
    Schema.Struct({
      hasDiscrepancy: Schema.Boolean,
      diffDays: Schema.Finite.check(Schema.isInt()).check(Schema.isGreaterThanOrEqualTo(0)),
      threshold: Schema.Finite.check(Schema.isInt()).check(Schema.isGreaterThanOrEqualTo(0)),
      message: Schema.String,
    }),
  ),
  decision: Schema.Struct({
    reason: Schema.Literals([
      "mode-dum",
      "mode-manual",
      "usg-only",
      "usg-only-third-trimester",
      "usg-only-unconfirmed",
      "dum-usg-concordant",
      "usg-redating",
      "third-trimester-usg-redating",
      "subsequent-ultrasound-review",
    ]),
    message: Schema.String,
    requiresClinicalReview: Schema.Boolean,
  }),
  interpretation: clinicalInterpretationSchema,
  projection: Schema.optional(
    Schema.Union([
      Schema.Struct({ ok: Schema.Literal(true), weeks: weeksSchema, days: daysSchema }),
      Schema.Struct({ ok: Schema.Literal(false), reason: Schema.String }),
    ]),
  ),
  candidates: Schema.Struct({
    dum: Schema.NullOr(gestCalcCandidateSchema),
    usg: Schema.NullOr(gestCalcCandidateSchema),
    manual: Schema.NullOr(gestCalcCandidateSchema),
  }),
});

export type GestCalcResult = typeof gestCalcResultSchema.Type;
