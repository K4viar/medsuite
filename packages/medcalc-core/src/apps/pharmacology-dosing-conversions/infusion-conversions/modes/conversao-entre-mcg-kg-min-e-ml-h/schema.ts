import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../../../shared/clinical/index";

const finiteNumber = Schema.Finite;

export const infusionConversionInputSchema = Schema.Struct({
  mode: Schema.Literals(["dose-to-rate", "rate-to-dose"]),
  weightKg: finiteNumber.check(Schema.isGreaterThan(0)).check(Schema.isLessThanOrEqualTo(500)),
  drugAmountMg: finiteNumber
    .check(Schema.isGreaterThan(0))
    .check(Schema.isLessThanOrEqualTo(100000)),
  diluentVolumeMl: finiteNumber
    .check(Schema.isGreaterThan(0))
    .check(Schema.isLessThanOrEqualTo(10000)),
  doseMcgKgMin: finiteNumber
    .check(Schema.isGreaterThanOrEqualTo(0))
    .check(Schema.isLessThanOrEqualTo(10000)),
  rateMlH: finiteNumber
    .check(Schema.isGreaterThanOrEqualTo(0))
    .check(Schema.isLessThanOrEqualTo(10000)),
}).check(
  Schema.makeFilter((input) => {
    const issues: Schema.FilterIssue[] = [];
    if (input.mode === "dose-to-rate") {
      if (input.doseMcgKgMin <= 0) {
        issues.push({
          path: ["doseMcgKgMin"],
          issue: "Informe dose positiva.",
        });
      }
      if (input.rateMlH !== 0) {
        issues.push({
          path: ["rateMlH"],
          issue: "Deixe mL/h vazio na conversão de dose.",
        });
      }
      return issues;
    }

    if (input.rateMlH <= 0) {
      issues.push({
        path: ["rateMlH"],
        issue: "Informe velocidade positiva.",
      });
    }
    if (input.doseMcgKgMin !== 0) {
      issues.push({
        path: ["doseMcgKgMin"],
        issue: "Deixe dose vazia na conversão de mL/h.",
      });
    }

    return issues;
  }),
);

export const infusionConversionResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    concentrationMcgMl: finiteNumber.check(Schema.isGreaterThan(0)),
    doseMcgKgMin: finiteNumber.check(Schema.isGreaterThan(0)),
    rateMlH: finiteNumber.check(Schema.isGreaterThan(0)),
  }),
);

export type InfusionConversionInput = typeof infusionConversionInputSchema.Type;
export type InfusionConversionResult = typeof infusionConversionResultSchema.Type;
