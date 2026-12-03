import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../../../shared/clinical/index";

export const timiNsteRiskBandSchema = Schema.Literals(["low", "intermediate", "high"]);

export const timiNsteInputSchema = Schema.Struct({
  isAgeAtLeast65: Schema.Boolean,
  hasAtLeastThreeCadRiskFactors: Schema.Boolean,
  hasKnownCadStenosisAtLeast50Percent: Schema.Boolean,
  hasAspirinUseInPastSevenDays: Schema.Boolean,
  hasSevereAnginaInPast24Hours: Schema.Boolean,
  hasStDeviationAtLeastHalfMm: Schema.Boolean,
  hasPositiveCardiacMarker: Schema.Boolean,
});

export const timiNsteResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    score: Schema.Finite,
    riskBand: timiNsteRiskBandSchema,
    eventRiskPercent: Schema.Finite,
  }),
);

export type TimiNsteInput = typeof timiNsteInputSchema.Type;
export type TimiNsteResult = typeof timiNsteResultSchema.Type;
export type TimiNsteRiskBand = typeof timiNsteRiskBandSchema.Type;
