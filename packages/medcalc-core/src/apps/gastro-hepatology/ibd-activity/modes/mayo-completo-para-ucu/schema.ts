import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../../../shared/clinical/index";

export const mayoSubscoreSchema = Schema.Union([
  Schema.Literal(0),
  Schema.Literal(1),
  Schema.Literal(2),
  Schema.Literal(3),
]);
export const mayoActivityBandSchema = Schema.Literals([
  "remission",
  "unclassified",
  "mild",
  "moderate",
  "severe",
]);

export const mayoInputSchema = Schema.Struct({
  stoolFrequencyScore: mayoSubscoreSchema,
  rectalBleedingScore: mayoSubscoreSchema,
  endoscopyScore: mayoSubscoreSchema,
  physicianGlobalScore: mayoSubscoreSchema,
});

export const mayoResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    score: Schema.Finite.check(Schema.isInt())
      .check(Schema.isGreaterThanOrEqualTo(0))
      .check(Schema.isLessThanOrEqualTo(12)),
    activityBand: mayoActivityBandSchema,
  }),
);

export type MayoActivityBand = typeof mayoActivityBandSchema.Type;
export type MayoInput = typeof mayoInputSchema.Type;
export type MayoResult = typeof mayoResultSchema.Type;
export type MayoSubscore = typeof mayoSubscoreSchema.Type;
