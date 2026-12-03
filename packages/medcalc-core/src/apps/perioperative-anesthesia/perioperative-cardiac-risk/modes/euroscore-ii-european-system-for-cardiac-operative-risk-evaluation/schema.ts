import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../../../shared/clinical/index";

export const euroscoreIiSexSchema = Schema.Literals(["male", "female"]);
export const euroscoreIiRenalFunctionSchema = Schema.Literals([
  "normal",
  "moderate",
  "severe",
  "dialysis",
]);
export const euroscoreIiLvFunctionSchema = Schema.Literals([
  "good",
  "moderate",
  "poor",
  "very-poor",
]);
export const euroscoreIiPulmonaryPressureSchema = Schema.Literals(["normal", "moderate", "severe"]);
export const euroscoreIiUrgencySchema = Schema.Literals([
  "elective",
  "urgent",
  "emergency",
  "salvage",
]);
export const euroscoreIiProcedureWeightSchema = Schema.Literals([
  "isolated-cabg",
  "single-non-cabg",
  "two-procedures",
  "three-or-more",
]);
export const euroscoreIiNyhaClassSchema = Schema.Union([
  Schema.Literal(1),
  Schema.Literal(2),
  Schema.Literal(3),
  Schema.Literal(4),
]);

export const euroscoreIiInputSchema = Schema.Struct({
  ageYears: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(18))
    .check(Schema.isLessThanOrEqualTo(95)),
  sex: euroscoreIiSexSchema,
  nyhaClass: euroscoreIiNyhaClassSchema,
  hasCcsClass4Angina: Schema.Boolean,
  hasInsulinDiabetes: Schema.Boolean,
  hasExtracardiacArteriopathy: Schema.Boolean,
  hasChronicPulmonaryDisease: Schema.Boolean,
  hasPoorMobility: Schema.Boolean,
  hasPreviousCardiacSurgery: Schema.Boolean,
  renalFunction: euroscoreIiRenalFunctionSchema,
  hasActiveEndocarditis: Schema.Boolean,
  hasCriticalPreoperativeState: Schema.Boolean,
  lvFunction: euroscoreIiLvFunctionSchema,
  hasRecentMi: Schema.Boolean,
  pulmonaryPressure: euroscoreIiPulmonaryPressureSchema,
  urgency: euroscoreIiUrgencySchema,
  procedureWeight: euroscoreIiProcedureWeightSchema,
  hasThoracicAortaSurgery: Schema.Boolean,
});

export const euroscoreIiResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    value: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
      Schema.isLessThanOrEqualTo(100),
    ),
    mortalityPercent: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
      Schema.isLessThanOrEqualTo(100),
    ),
    linearPredictor: Schema.Finite,
  }),
);

export type EuroscoreIiInput = typeof euroscoreIiInputSchema.Type;
export type EuroscoreIiLvFunction = typeof euroscoreIiLvFunctionSchema.Type;
export type EuroscoreIiProcedureWeight = typeof euroscoreIiProcedureWeightSchema.Type;
export type EuroscoreIiPulmonaryPressure = typeof euroscoreIiPulmonaryPressureSchema.Type;
export type EuroscoreIiRenalFunction = typeof euroscoreIiRenalFunctionSchema.Type;
export type EuroscoreIiResult = typeof euroscoreIiResultSchema.Type;
export type EuroscoreIiSex = typeof euroscoreIiSexSchema.Type;
export type EuroscoreIiUrgency = typeof euroscoreIiUrgencySchema.Type;
