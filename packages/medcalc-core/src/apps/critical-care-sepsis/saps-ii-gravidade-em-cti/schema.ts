import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../shared/clinical/index";

export const sapsIiAdmissionTypeSchema = Schema.Literals([
  "scheduled-surgical",
  "medical",
  "unscheduled-surgical",
]);
export const sapsIiChronicDiseaseSchema = Schema.Literals([
  "none",
  "metastatic-cancer",
  "hematologic-malignancy",
  "aids",
]);

export const sapsIiInputSchema = Schema.Struct({
  ageYears: Schema.Finite.check(Schema.isInt()).check(Schema.isGreaterThanOrEqualTo(18)),
  heartRateBpm: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)),
  systolicBpMmHg: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)),
  temperatureC: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)),
  isMechanicallyVentilated: Schema.Boolean,
  pao2Fio2Ratio: Schema.optional(Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0))),
  bloodUreaNitrogenMgDl: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)),
  urineOutputMlDay: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)),
  sodiumMEqL: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)),
  potassiumMEqL: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)),
  bicarbonateMEqL: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)),
  bilirubinMgDl: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)),
  whiteBloodCell10e3PerUl: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)),
  glasgowComaScale: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(3))
    .check(Schema.isLessThanOrEqualTo(15)),
  chronicDisease: sapsIiChronicDiseaseSchema,
  admissionType: sapsIiAdmissionTypeSchema,
}).check(
  Schema.makeFilter((input) => {
    const issues: Schema.FilterIssue[] = [];
    if (input.isMechanicallyVentilated && input.pao2Fio2Ratio == null) {
      issues.push({
        path: ["pao2Fio2Ratio"],
        issue: "Informe PaO2/FiO2 se houve ventilação mecânica ou CPAP nas últimas 24 horas.",
      });
    }

    return issues;
  }),
);

export const sapsIiResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    score: Schema.Finite,
    mortalityPercent: Schema.Finite,
  }),
);

export type SapsIiAdmissionType = typeof sapsIiAdmissionTypeSchema.Type;
export type SapsIiChronicDisease = typeof sapsIiChronicDiseaseSchema.Type;
export type SapsIiInput = typeof sapsIiInputSchema.Type;
export type SapsIiResult = typeof sapsIiResultSchema.Type;
