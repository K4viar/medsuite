import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../../../shared/clinical/index";

const finiteNumber = Schema.Finite;

export const pediatricMgKgHourInfusionInputSchema = Schema.Struct({
  mode: Schema.Literals(["dose-to-rate", "rate-to-dose"]),
  weightKg: finiteNumber.check(Schema.isGreaterThan(0)).check(Schema.isLessThanOrEqualTo(300)),
  drugAmountMg: finiteNumber
    .check(Schema.isGreaterThan(0))
    .check(Schema.isLessThanOrEqualTo(100000)),
  finalVolumeMl: finiteNumber
    .check(Schema.isGreaterThan(0))
    .check(Schema.isLessThanOrEqualTo(10000)),
  doseMgKgHour: finiteNumber
    .check(Schema.isGreaterThanOrEqualTo(0))
    .check(Schema.isLessThanOrEqualTo(10000)),
  rateMlHour: finiteNumber
    .check(Schema.isGreaterThanOrEqualTo(0))
    .check(Schema.isLessThanOrEqualTo(10000)),
}).check(
  Schema.makeFilter((input) => {
    const issues: Schema.FilterIssue[] = [];
    if (input.mode === "dose-to-rate") {
      if (input.doseMgKgHour <= 0) {
        issues.push({
          path: ["doseMgKgHour"],
          issue: "Informe dose positiva.",
        });
      }
      if (input.rateMlHour !== 0) {
        issues.push({
          path: ["rateMlHour"],
          issue: "Deixe mL/h vazio na conversão de dose.",
        });
      }
      return issues;
    }

    if (input.rateMlHour <= 0) {
      issues.push({
        path: ["rateMlHour"],
        issue: "Informe velocidade positiva.",
      });
    }
    if (input.doseMgKgHour !== 0) {
      issues.push({
        path: ["doseMgKgHour"],
        issue: "Deixe dose vazia na conversão de mL/h.",
      });
    }

    return issues;
  }),
);

export const pediatricMgKgHourInfusionResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    concentrationMgMl: finiteNumber.check(Schema.isGreaterThan(0)),
    doseMgKgHour: finiteNumber.check(Schema.isGreaterThan(0)),
    rateMlHour: finiteNumber.check(Schema.isGreaterThan(0)),
  }),
);

export type PediatricMgKgHourInfusionInput = typeof pediatricMgKgHourInfusionInputSchema.Type;
export type PediatricMgKgHourInfusionResult = typeof pediatricMgKgHourInfusionResultSchema.Type;
