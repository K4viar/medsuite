import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../../../shared/clinical/index";

const finiteNumber = Schema.Finite;

const dropFactorSchema = finiteNumber
  .check(Schema.isInt())
  .check(Schema.isGreaterThan(0))
  .check(Schema.isLessThanOrEqualTo(200));
export const dropsConversionModeSchema = Schema.Literals(["drops-to-rate", "rate-to-drops"]);

export const dropsConversionInputSchema = Schema.Struct({
  mode: dropsConversionModeSchema,
  dropsPerMinute: finiteNumber
    .check(Schema.isGreaterThanOrEqualTo(0))
    .check(Schema.isLessThanOrEqualTo(1000)),
  mlPerHour: finiteNumber
    .check(Schema.isGreaterThanOrEqualTo(0))
    .check(Schema.isLessThanOrEqualTo(60000)),
  dropFactorGttPerMl: dropFactorSchema,
}).check(
  Schema.makeFilter((input) => {
    const issues: Schema.FilterIssue[] = [];
    if (input.mode === "drops-to-rate") {
      if (input.dropsPerMinute <= 0) {
        issues.push({
          path: ["dropsPerMinute"],
          issue: "Informe gotas/min positivas.",
        });
      }
      if (input.mlPerHour !== 0) {
        issues.push({
          path: ["mlPerHour"],
          issue: "Deixe mL/h vazio na conversão gotas/min.",
        });
      }
      return issues;
    }

    if (input.mlPerHour <= 0) {
      issues.push({ path: ["mlPerHour"], issue: "Informe mL/h positivo." });
    }
    if (input.dropsPerMinute !== 0) {
      issues.push({
        path: ["dropsPerMinute"],
        issue: "Deixe gotas/min vazio na conversão mL/h.",
      });
    }

    return issues;
  }),
);

export const dropsConversionResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    mlPerHour: finiteNumber.check(Schema.isGreaterThan(0)),
    mlPerMinute: finiteNumber.check(Schema.isGreaterThan(0)),
    dropsPerMinute: finiteNumber.check(Schema.isGreaterThan(0)),
  }),
);

export type DropsConversionInput = typeof dropsConversionInputSchema.Type;
export type DropsConversionResult = typeof dropsConversionResultSchema.Type;
export type DropsConversionMode = typeof dropsConversionModeSchema.Type;
