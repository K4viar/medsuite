import { Schema } from "effect";
import { strictStruct } from "../../../shared/schema";

import { simpleCalculatorResultSchema } from "../../../shared/clinical/index";

export const malignantHyperthermiaProbabilitySchema = Schema.Literals([
  "almost-never",
  "unlikely",
  "less-than-likely",
  "greater-than-likely",
  "very-likely",
  "almost-certain",
]);

export const malignantHyperthermiaRigiditySchema = Schema.Literals([
  "none",
  "generalized-rigidity",
  "masseter-spasm",
]);
export const malignantHyperthermiaMuscleBreakdownSchema = Schema.Literals([
  "none",
  "ck-with-succinylcholine",
  "ck-without-succinylcholine",
  "cola-urine",
  "urine-myoglobin",
  "serum-myoglobin",
  "hyperkalemia",
]);
export const malignantHyperthermiaRespiratoryAcidosisSchema = Schema.Literals([
  "none",
  "etco2-controlled",
  "paco2-controlled",
  "etco2-spontaneous",
  "paco2-spontaneous",
  "inappropriate-hypercarbia",
  "inappropriate-tachypnea",
]);
export const malignantHyperthermiaTemperatureIncreaseSchema = Schema.Literals([
  "none",
  "rapid-increase",
  "temperature-over-388",
]);
export const malignantHyperthermiaCardiacInvolvementSchema = Schema.Literals([
  "none",
  "sinus-tachycardia",
  "ventricular-arrhythmia",
]);
export const malignantHyperthermiaFamilyHistorySchema = Schema.Literals([
  "none",
  "first-degree-relative",
  "other-relative",
]);

export const malignantHyperthermiaInputSchema = strictStruct(
  Schema.Struct({
    rigidity: malignantHyperthermiaRigiditySchema,
    muscleBreakdown: malignantHyperthermiaMuscleBreakdownSchema,
    respiratoryAcidosis: malignantHyperthermiaRespiratoryAcidosisSchema,
    temperatureIncrease: malignantHyperthermiaTemperatureIncreaseSchema,
    cardiacInvolvement: malignantHyperthermiaCardiacInvolvementSchema,
    hasBaseDeficitOver8: Schema.Boolean,
    hasArterialPhBelow725: Schema.Boolean,
    hasDantroleneResponse: Schema.Boolean,
    familyHistory: malignantHyperthermiaFamilyHistorySchema,
    hasPersonalAnestheticHistory: Schema.Boolean,
    hasElevatedRestingCk: Schema.Boolean,
  }),
);

export const malignantHyperthermiaResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    score: Schema.Finite.check(Schema.isInt())
      .check(Schema.isGreaterThanOrEqualTo(0))
      .check(Schema.isLessThanOrEqualTo(88)),
    probability: malignantHyperthermiaProbabilitySchema,
  }),
);

export type MalignantHyperthermiaInput = typeof malignantHyperthermiaInputSchema.Type;
export type MalignantHyperthermiaProbability = typeof malignantHyperthermiaProbabilitySchema.Type;
export type MalignantHyperthermiaRigidity = typeof malignantHyperthermiaRigiditySchema.Type;
export type MalignantHyperthermiaMuscleBreakdown =
  typeof malignantHyperthermiaMuscleBreakdownSchema.Type;
export type MalignantHyperthermiaRespiratoryAcidosis =
  typeof malignantHyperthermiaRespiratoryAcidosisSchema.Type;
export type MalignantHyperthermiaTemperatureIncrease =
  typeof malignantHyperthermiaTemperatureIncreaseSchema.Type;
export type MalignantHyperthermiaCardiacInvolvement =
  typeof malignantHyperthermiaCardiacInvolvementSchema.Type;
export type MalignantHyperthermiaFamilyHistory =
  typeof malignantHyperthermiaFamilyHistorySchema.Type;
export type MalignantHyperthermiaResult = typeof malignantHyperthermiaResultSchema.Type;
