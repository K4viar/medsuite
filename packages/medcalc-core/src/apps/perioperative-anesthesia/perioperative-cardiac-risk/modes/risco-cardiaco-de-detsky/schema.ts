import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../../../shared/clinical/index";

export const detskyMiTimingSchema = Schema.Literals([
  "none",
  "more-than-6-months",
  "within-6-months",
]);
export const detskyAnginaStatusSchema = Schema.Literals(["none", "ccs-iii", "ccs-iv"]);
export const detskyPulmonaryEdemaTimingSchema = Schema.Literals(["none", "ever", "within-week"]);
export const detskyRiskClassSchema = Schema.Literals(["I", "II", "III"]);

export const detskyInputSchema = Schema.Struct({
  ageYears: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(40))
    .check(Schema.isLessThanOrEqualTo(120)),
  miTiming: detskyMiTimingSchema,
  hasUnstableAnginaWithinSixMonths: Schema.Boolean,
  anginaStatus: detskyAnginaStatusSchema,
  pulmonaryEdemaTiming: detskyPulmonaryEdemaTimingSchema,
  hasSuspectedCriticalAorticStenosis: Schema.Boolean,
  hasNonSinusRhythmOrMoreThanPacs: Schema.Boolean,
  hasMoreThanFivePvcsPerMinute: Schema.Boolean,
  hasEmergencySurgery: Schema.Boolean,
  hasPoorGeneralMedicalStatus: Schema.Boolean,
});

export const detskyResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    score: Schema.Finite.check(Schema.isInt())
      .check(Schema.isGreaterThanOrEqualTo(0))
      .check(Schema.isLessThanOrEqualTo(100))
      .check(Schema.isMultipleOf(5)),
    riskClass: detskyRiskClassSchema,
  }),
);

export type DetskyAnginaStatus = typeof detskyAnginaStatusSchema.Type;
export type DetskyInput = typeof detskyInputSchema.Type;
export type DetskyMiTiming = typeof detskyMiTimingSchema.Type;
export type DetskyPulmonaryEdemaTiming = typeof detskyPulmonaryEdemaTimingSchema.Type;
export type DetskyResult = typeof detskyResultSchema.Type;
export type DetskyRiskClass = typeof detskyRiskClassSchema.Type;
