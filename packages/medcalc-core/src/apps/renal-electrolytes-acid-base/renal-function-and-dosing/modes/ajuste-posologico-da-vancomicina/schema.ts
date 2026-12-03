import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../../../shared/clinical/index";

export const vancomycinAdjustmentInputSchema = Schema.Struct({
  ageYears: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(18))
    .check(Schema.isLessThanOrEqualTo(120)),
  currentDailyDoseMg: Schema.Finite.check(Schema.isGreaterThan(0)).check(
    Schema.isLessThanOrEqualTo(10_000),
  ),
  currentAuc24: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(100)).check(
    Schema.isLessThanOrEqualTo(1_500),
  ),
  targetAuc24: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(400)).check(
    Schema.isLessThanOrEqualTo(600),
  ),
  infectionScope: Schema.Literals(["serious-mrsa", "other-mrsa-local-protocol"]),
  acceptsMicOneMgLAssumption: Schema.Boolean,
  hasReliableCurrentAuc: Schema.Boolean,
  hasStablePharmacokinetics: Schema.Boolean,
  isPregnant: Schema.Boolean,
  isReceivingKidneyReplacementTherapy: Schema.Boolean,
});

export const vancomycinExposureBandSchema = Schema.Literals([
  "below-target",
  "in-target",
  "above-target",
]);

export const vancomycinAdjustmentResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    currentExposureBand: vancomycinExposureBandSchema,
    estimatedTargetDailyDoseMg: Schema.Finite,
    lowerDailyDoseForAuc400Mg: Schema.Finite,
    upperDailyDoseForAuc600Mg: Schema.Finite,
    percentChange: Schema.Finite,
  }),
);

export type VancomycinAdjustmentInput = typeof vancomycinAdjustmentInputSchema.Type;
export type VancomycinExposureBand = typeof vancomycinExposureBandSchema.Type;
export type VancomycinAdjustmentResult = typeof vancomycinAdjustmentResultSchema.Type;
