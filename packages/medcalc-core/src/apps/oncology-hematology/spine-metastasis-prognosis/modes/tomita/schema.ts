import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../../../shared/clinical/index";

export const tomitaStrategyBandSchema = Schema.Literals([
  "long-term-local-control",
  "middle-term-local-control",
  "palliative",
  "supportive",
]);

export const tomitaInputSchema = Schema.Struct({
  primaryTumorGrowthPoints: Schema.Union([Schema.Literal(1), Schema.Literal(2), Schema.Literal(4)]),
  visceralMetastasesPoints: Schema.Union([Schema.Literal(0), Schema.Literal(2), Schema.Literal(4)]),
  boneMetastasesPoints: Schema.Union([Schema.Literal(1), Schema.Literal(2)]),
});

export const tomitaResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    score: Schema.Finite.check(Schema.isInt())
      .check(Schema.isGreaterThanOrEqualTo(2))
      .check(Schema.isLessThanOrEqualTo(10)),
    strategyBand: tomitaStrategyBandSchema,
  }),
);

export type TomitaInput = typeof tomitaInputSchema.Type;
export type TomitaResult = typeof tomitaResultSchema.Type;
export type TomitaStrategyBand = typeof tomitaStrategyBandSchema.Type;
