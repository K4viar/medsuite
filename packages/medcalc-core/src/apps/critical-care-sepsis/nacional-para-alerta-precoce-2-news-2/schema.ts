import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../shared/clinical/index";

export const news2Spo2ScaleSchema = Schema.Literals(["scale-1", "scale-2"]);
export const news2ConsciousnessSchema = Schema.Literals([
  "alert",
  "new-confusion",
  "voice",
  "pain",
  "unresponsive",
]);
export const news2RiskBandSchema = Schema.Literals(["low", "low-medium", "medium", "high"]);

export const news2InputSchema = Schema.Struct({
  ageYears: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(0))
    .check(Schema.isLessThanOrEqualTo(130)),
  isPregnant: Schema.Boolean,
  hasSpinalCordInjury: Schema.Boolean,
  respiratoryRate: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)),
  oxygenSaturationPercent: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
    Schema.isLessThanOrEqualTo(100),
  ),
  spo2Scale: news2Spo2ScaleSchema,
  hasBloodGasConfirmedHypercapnicRespiratoryFailure: Schema.optional(Schema.Boolean),
  hasDocumentedScale2Decision: Schema.optional(Schema.Boolean),
  supplementalOxygen: Schema.Boolean,
  temperatureC: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)),
  systolicBp: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)),
  heartRate: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)),
  consciousness: news2ConsciousnessSchema,
});

export const news2ResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    score: Schema.Finite.check(Schema.isInt())
      .check(Schema.isGreaterThanOrEqualTo(0))
      .check(Schema.isLessThanOrEqualTo(20)),
    riskBand: news2RiskBandSchema,
  }),
);

export type News2Consciousness = typeof news2ConsciousnessSchema.Type;
export type News2Input = typeof news2InputSchema.Type;
export type News2Result = typeof news2ResultSchema.Type;
export type News2Spo2Scale = typeof news2Spo2ScaleSchema.Type;
