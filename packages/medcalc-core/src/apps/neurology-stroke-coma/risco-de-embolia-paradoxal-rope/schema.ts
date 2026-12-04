import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../shared/clinical/index";

export const ropeAgeBandSchema = Schema.Literals([
  "18-29",
  "30-39",
  "40-49",
  "50-59",
  "60-69",
  "70-plus",
]);
export const ropePascalClassSchema = Schema.Literals(["unlikely", "possible", "probable"]);
export const ropeRiskEstimateBandSchema = Schema.Literals(["0-3", "4", "5", "6", "7", "8", "9-10"]);

export const ropeRiskEstimateSchema = Schema.Struct({
  scoreBand: ropeRiskEstimateBandSchema,
  pfoAttributableFractionPercent: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(0))
    .check(Schema.isLessThanOrEqualTo(100)),
  pfoAttributableFractionCiPercent: Schema.Struct({
    lower: Schema.Finite.check(Schema.isInt())
      .check(Schema.isGreaterThanOrEqualTo(0))
      .check(Schema.isLessThanOrEqualTo(100)),
    upper: Schema.Finite.check(Schema.isInt())
      .check(Schema.isGreaterThanOrEqualTo(0))
      .check(Schema.isLessThanOrEqualTo(100)),
  }),
  twoYearStrokeTiaRecurrencePercent: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(0))
    .check(Schema.isLessThanOrEqualTo(100)),
  twoYearStrokeTiaRecurrenceCiPercent: Schema.Struct({
    lower: Schema.Finite.check(Schema.isInt())
      .check(Schema.isGreaterThanOrEqualTo(0))
      .check(Schema.isLessThanOrEqualTo(100)),
    upper: Schema.Finite.check(Schema.isInt())
      .check(Schema.isGreaterThanOrEqualTo(0))
      .check(Schema.isLessThanOrEqualTo(100)),
  }),
});

export const ropeInputSchema = Schema.Struct({
  ageBand: ropeAgeBandSchema,
  noHypertension: Schema.Boolean,
  noDiabetes: Schema.Boolean,
  noPriorStrokeOrTia: Schema.Boolean,
  nonsmoker: Schema.Boolean,
  corticalInfarct: Schema.Boolean,
  highRiskPfoFeature: Schema.Boolean,
});

export const ropeResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    score: Schema.Finite.check(Schema.isInt())
      .check(Schema.isGreaterThanOrEqualTo(0))
      .check(Schema.isLessThanOrEqualTo(10)),
    pascalClass: ropePascalClassSchema,
    riskEstimate: ropeRiskEstimateSchema,
  }),
);

export type RopeAgeBand = typeof ropeAgeBandSchema.Type;
export type RopeRiskEstimate = typeof ropeRiskEstimateSchema.Type;
export type RopeInput = typeof ropeInputSchema.Type;
export type RopeResult = typeof ropeResultSchema.Type;
