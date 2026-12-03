import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../../../shared/clinical/index";

export const graceKillipClassSchema = Schema.Union([
  Schema.Literal(1),
  Schema.Literal(2),
  Schema.Literal(3),
  Schema.Literal(4),
]);
export const graceRiskBandSchema = Schema.Literals(["low", "intermediate", "high"]);

export const graceInputSchema = Schema.Struct({
  ageYears: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(18)).check(
    Schema.isLessThanOrEqualTo(120),
  ),
  heartRateBpm: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(20)).check(
    Schema.isLessThanOrEqualTo(260),
  ),
  systolicBpMmHg: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(40)).check(
    Schema.isLessThanOrEqualTo(260),
  ),
  creatinineMgDl: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
    Schema.isLessThanOrEqualTo(20),
  ),
  killipClass: graceKillipClassSchema,
  hasCardiacArrestAtAdmission: Schema.Boolean,
  hasStSegmentDeviation: Schema.Boolean,
  hasElevatedCardiacMarkers: Schema.Boolean,
});

export const graceResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    score: Schema.Finite,
    rawScore: Schema.Finite,
    riskBand: graceRiskBandSchema,
  }),
);

export type GraceInput = typeof graceInputSchema.Type;
export type GraceKillipClass = typeof graceKillipClassSchema.Type;
export type GraceResult = typeof graceResultSchema.Type;
export type GraceRiskBand = typeof graceRiskBandSchema.Type;
