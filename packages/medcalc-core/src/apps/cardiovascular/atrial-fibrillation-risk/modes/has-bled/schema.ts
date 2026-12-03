import { Schema } from "effect";
import { clinicalInterpretationSchema } from "../../../../../shared/clinical/index";

export const hasBledInputSchema = Schema.Struct({
  hypertension: Schema.Boolean,
  abnormalRenalFunction: Schema.Boolean,
  abnormalLiverFunction: Schema.Boolean,
  priorStroke: Schema.Boolean,
  bleedingHistoryOrPredisposition: Schema.Boolean,
  labileInr: Schema.Boolean,
  ageOver65: Schema.Boolean,
  drugsPredisposingBleeding: Schema.Boolean,
  alcoholUse: Schema.Boolean,
});

export type HasBledInput = typeof hasBledInputSchema.Type;

export const hasBledRiskLevelSchema = Schema.Literals(["low", "moderate", "high"]);

export const hasBledRawResultSchema = Schema.Struct({
  score: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(0))
    .check(Schema.isLessThanOrEqualTo(9)),
  riskLevel: hasBledRiskLevelSchema,
  annualBleedingRisk: Schema.String,
  contributingFactors: Schema.Array(Schema.String),
});

export type HasBledRawResult = typeof hasBledRawResultSchema.Type;

export const hasBledResultSchema = hasBledRawResultSchema.pipe(
  Schema.fieldsAssign({
    interpretation: clinicalInterpretationSchema,
  }),
);

export type HasBledResult = typeof hasBledResultSchema.Type;
