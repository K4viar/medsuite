import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../../../shared/clinical/index";

export const timiStemiAgeBandSchema = Schema.Literals(["under-65", "65-74", "75-or-older"]);
export const timiStemiRiskBandSchema = Schema.Literals(["low", "intermediate", "high"]);

export const timiStemiInputSchema = Schema.Struct({
  ageBand: timiStemiAgeBandSchema,
  hasDiabetesHypertensionOrAngina: Schema.Boolean,
  hasSystolicBpLessThan100: Schema.Boolean,
  hasHeartRateGreaterThan100: Schema.Boolean,
  hasKillipClassIiToIv: Schema.Boolean,
  hasWeightLessThan67Kg: Schema.Boolean,
  hasAnteriorStElevationOrLbbb: Schema.Boolean,
  hasTimeToTreatmentGreaterThanFourHours: Schema.Boolean,
});

export const timiStemiResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    score: Schema.Finite,
    riskBand: timiStemiRiskBandSchema,
    mortalityRiskPercent: Schema.Finite,
  }),
);

export type TimiStemiAgeBand = typeof timiStemiAgeBandSchema.Type;
export type TimiStemiInput = typeof timiStemiInputSchema.Type;
export type TimiStemiResult = typeof timiStemiResultSchema.Type;
export type TimiStemiRiskBand = typeof timiStemiRiskBandSchema.Type;
