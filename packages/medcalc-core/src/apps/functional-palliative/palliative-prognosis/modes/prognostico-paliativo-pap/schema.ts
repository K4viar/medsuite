import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../../../shared/clinical/index";

export const papKpsBandSchema = Schema.Literals(["at-least-30", "10-20"]);

export const papClinicalPredictionSchema = Schema.Literals([
  "over-12",
  "11-12",
  "9-10",
  "7-8",
  "5-6",
  "3-4",
  "1-2",
]);

export const papWbcBandSchema = Schema.Literals(["4.8-to-8.5", "over-8.5-to-11", "over-11"]);
export const papLymphocyteBandSchema = Schema.Literals(["20-to-40", "12-19.9", "less-than-12"]);
export const papRiskGroupSchema = Schema.Literals(["A", "B", "C"]);

export const papInputSchema = Schema.Struct({
  hasDyspnea: Schema.Boolean,
  hasAnorexia: Schema.Boolean,
  kpsBand: papKpsBandSchema,
  clinicalPredictionWeeks: papClinicalPredictionSchema,
  wbcBand: papWbcBandSchema,
  lymphocytePercentBand: papLymphocyteBandSchema,
});

export const papResultSchema = simpleCalculatorResultSchema
  .pipe(
    Schema.fieldsAssign({
      value: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
        Schema.isLessThanOrEqualTo(17.5),
      ),
      score: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
        Schema.isLessThanOrEqualTo(17.5),
      ),
      riskGroup: papRiskGroupSchema,
    }),
  )
  .check(
    Schema.makeFilter((result) =>
      result.value === result.score
        ? undefined
        : { path: ["value"], issue: "value deve ser igual a score" },
    ),
  );

export type PapClinicalPrediction = typeof papClinicalPredictionSchema.Type;
export type PapInput = typeof papInputSchema.Type;
export type PapKpsBand = typeof papKpsBandSchema.Type;
export type PapLymphocyteBand = typeof papLymphocyteBandSchema.Type;
export type PapResult = typeof papResultSchema.Type;
export type PapRiskGroup = typeof papRiskGroupSchema.Type;
export type PapWbcBand = typeof papWbcBandSchema.Type;
