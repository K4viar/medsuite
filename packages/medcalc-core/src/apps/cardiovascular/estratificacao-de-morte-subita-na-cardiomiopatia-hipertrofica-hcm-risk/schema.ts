import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../shared/clinical/index";

export const hcmRiskScdBandSchema = Schema.Literals(["low", "intermediate", "high"]);

export const hcmRiskScdInputSchema = Schema.Struct({
  ageYears: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(16)).check(
    Schema.isLessThanOrEqualTo(80),
  ),
  maxWallThicknessMm: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(10)).check(
    Schema.isLessThanOrEqualTo(35),
  ),
  leftAtrialDiameterMm: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(28)).check(
    Schema.isLessThanOrEqualTo(67),
  ),
  maxLvotGradientMmHg: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
    Schema.isLessThanOrEqualTo(154),
  ),
  hasFamilyHistoryScd: Schema.Boolean,
  hasNsvt: Schema.Boolean,
  hasUnexplainedSyncope: Schema.Boolean,
  hasPriorCardiacArrestVfOrSustainedVt: Schema.Boolean,
  hasLvefBelow50Percent: Schema.Boolean,
  hasLvApicalAneurysm: Schema.Boolean,
  hasExtensiveLge: Schema.Boolean,
});

export const hcmRiskScdResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    prognosticIndex: Schema.Finite,
    riskPercent: Schema.Finite,
    riskBand: hcmRiskScdBandSchema,
  }),
);

export type HcmRiskScdBand = typeof hcmRiskScdBandSchema.Type;
export type HcmRiskScdInput = typeof hcmRiskScdInputSchema.Type;
export type HcmRiskScdResult = typeof hcmRiskScdResultSchema.Type;
