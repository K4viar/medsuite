import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../shared/clinical/index";

export const apacheAdmissionTypeSchema = Schema.Literals([
  "elective-postoperative",
  "nonoperative-or-emergency-postoperative",
]);

export const apacheInputSchema = Schema.Struct({
  temperatureC: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
    Schema.isLessThanOrEqualTo(50),
  ),
  meanArterialPressureMmHg: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
    Schema.isLessThanOrEqualTo(500),
  ),
  heartRateBpm: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(0))
    .check(Schema.isLessThanOrEqualTo(500)),
  respiratoryRateBpm: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(0))
    .check(Schema.isLessThanOrEqualTo(200)),
  fio2Fraction: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0.21)).check(
    Schema.isLessThanOrEqualTo(1),
  ),
  pao2MmHg: Schema.optional(
    Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(Schema.isLessThanOrEqualTo(800)),
  ),
  aaGradientMmHg: Schema.optional(
    Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(Schema.isLessThanOrEqualTo(1000)),
  ),
  arterialPh: Schema.optional(
    Schema.Finite.check(Schema.isGreaterThanOrEqualTo(6)).check(Schema.isLessThanOrEqualTo(8.5)),
  ),
  serumBicarbonateMEqL: Schema.optional(
    Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(Schema.isLessThanOrEqualTo(150)),
  ),
  sodiumMmolL: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(50)).check(
    Schema.isLessThanOrEqualTo(250),
  ),
  potassiumMmolL: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
    Schema.isLessThanOrEqualTo(15),
  ),
  creatinineMgDl: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
    Schema.isLessThanOrEqualTo(50),
  ),
  hematocritPercent: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
    Schema.isLessThanOrEqualTo(100),
  ),
  wbc10e3uL: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
    Schema.isLessThanOrEqualTo(1000),
  ),
  gcs: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(3))
    .check(Schema.isLessThanOrEqualTo(15)),
  ageYears: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(16))
    .check(Schema.isLessThanOrEqualTo(130)),
  hasAcuteRenalFailure: Schema.Boolean,
  hasSevereChronicOrganInsufficiency: Schema.Boolean,
  admissionType: Schema.optional(apacheAdmissionTypeSchema),
}).check(
  Schema.makeFilter((input) => {
    const issues: Schema.FilterIssue[] = [];
    if (input.fio2Fraction >= 0.5 && input.aaGradientMmHg == null) {
      issues.push({
        path: ["aaGradientMmHg"],
        issue: "Informe o gradiente A-a quando a FiO2 for maior ou igual a 0,50.",
      });
    }

    if (input.fio2Fraction < 0.5 && input.pao2MmHg == null) {
      issues.push({
        path: ["pao2MmHg"],
        issue: "Informe a PaO2 quando a FiO2 for menor que 0,50.",
      });
    }

    if (input.arterialPh == null && input.serumBicarbonateMEqL == null) {
      issues.push({
        path: ["arterialPh"],
        issue:
          "Informe o pH arterial ou, se não houver gasometria arterial, o bicarbonato sérico venoso.",
      });
    }

    if (input.hasSevereChronicOrganInsufficiency && input.admissionType == null) {
      issues.push({
        path: ["admissionType"],
        issue: "Informe o tipo de admissão quando houver critério de saúde crônica do APACHE-II.",
      });
    }

    return issues;
  }),
);

export const apacheResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    score: Schema.Finite,
    acutePhysiologyScore: Schema.Finite,
    agePoints: Schema.Finite,
    chronicHealthPoints: Schema.Finite,
  }),
);

export type ApacheAdmissionType = typeof apacheAdmissionTypeSchema.Type;
export type ApacheInput = typeof apacheInputSchema.Type;
export type ApacheResult = typeof apacheResultSchema.Type;
