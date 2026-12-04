import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../shared/clinical/index";

export const abcd2ClinicalFeatureSchema = Schema.Literals([
  "unilateral-weakness",
  "speech-without-weakness",
  "other",
]);

export const abcd2InputSchema = Schema.Struct({
  ageYears: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(18))
    .check(Schema.isLessThanOrEqualTo(120)),
  systolicBp: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(40)).check(
    Schema.isLessThanOrEqualTo(300),
  ),
  diastolicBp: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(20)).check(
    Schema.isLessThanOrEqualTo(200),
  ),
  clinicalFeature: abcd2ClinicalFeatureSchema,
  durationMinutes: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
    Schema.isLessThanOrEqualTo(1440),
  ),
  diabetes: Schema.Boolean,
});

export const abcd2RiskBandSchema = Schema.Literals(["low", "moderate", "high"]);

export const abcd2ResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    score: Schema.Finite.check(Schema.isInt())
      .check(Schema.isGreaterThanOrEqualTo(0))
      .check(Schema.isLessThanOrEqualTo(7)),
    riskBand: abcd2RiskBandSchema,
    twoDayStrokeRiskPercent: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
      Schema.isLessThanOrEqualTo(100),
    ),
  }),
);

export type Abcd2ClinicalFeature = typeof abcd2ClinicalFeatureSchema.Type;
export type Abcd2Input = typeof abcd2InputSchema.Type;
export type Abcd2Result = typeof abcd2ResultSchema.Type;
