import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../shared/clinical/index";

export const sevilleColonizationSchema = Schema.Literals([
  "absent",
  "one-or-two-sites",
  "three-or-more-sites",
]);
export const sevilleIcuStaySchema = Schema.Literals([
  "less-than-7-days",
  "7-to-15-days",
  "more-than-15-days",
]);
export const sevilleClinicalStatusSchema = Schema.Literals([
  "asymptomatic",
  "sepsis",
  "severe-sepsis",
  "septic-shock",
]);
export const sevilleRiskBandSchema = Schema.Literals(["low", "moderate", "high"]);

export const sevilleInputSchema = Schema.Struct({
  candidaColonization: sevilleColonizationSchema,
  hasCandiduriaGreaterThan10kCfuMl: Schema.Boolean,
  icuStay: sevilleIcuStaySchema,
  hasBroadSpectrumAntibioticsLongerThan7Days: Schema.Boolean,
  hasApacheIiGreaterThan15AtIcuAdmission: Schema.Boolean,
  hasMajorAbdominalSurgeryOrPancreatitis: Schema.Boolean,
  hasHemodialysisOrContinuousHemodiafiltration: Schema.Boolean,
  hasPrednisoneEquivalentGreaterThan500MgPast15Days: Schema.Boolean,
  hasAtLeastTwoInvasiveDevices: Schema.Boolean,
  hasParenteralNutrition: Schema.Boolean,
  clinicalStatus: sevilleClinicalStatusSchema,
  hasImprovementAfterVascularAccessRemoval: Schema.Boolean,
});

export const sevilleResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    score: Schema.Finite.check(Schema.isInt())
      .check(Schema.isGreaterThanOrEqualTo(-4))
      .check(Schema.isLessThanOrEqualTo(18)),
    riskBand: sevilleRiskBandSchema,
  }),
);

export type SevilleClinicalStatus = typeof sevilleClinicalStatusSchema.Type;
export type SevilleColonization = typeof sevilleColonizationSchema.Type;
export type SevilleIcuStay = typeof sevilleIcuStaySchema.Type;
export type SevilleInput = typeof sevilleInputSchema.Type;
export type SevilleResult = typeof sevilleResultSchema.Type;
export type SevilleRiskBand = typeof sevilleRiskBandSchema.Type;
