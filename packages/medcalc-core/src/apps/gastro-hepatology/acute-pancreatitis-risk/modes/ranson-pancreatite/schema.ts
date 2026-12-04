import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../../../shared/clinical/index";

export const ransonInputSchema = Schema.Struct({
  etiology: Schema.Literal("non-gallstone"),
  ageYears: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(18))
    .check(Schema.isLessThanOrEqualTo(120)),
  wbcPerMm3: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(0))
    .check(Schema.isLessThanOrEqualTo(500_000)),
  glucoseMgDl: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
    Schema.isLessThanOrEqualTo(2_000),
  ),
  ldhUPerL: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
    Schema.isLessThanOrEqualTo(100_000),
  ),
  astUPerL: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
    Schema.isLessThanOrEqualTo(100_000),
  ),
  hematocritFallPercentagePoints: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
    Schema.isLessThanOrEqualTo(100),
  ),
  bunChangeMgDl: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(-250)).check(
    Schema.isLessThanOrEqualTo(250),
  ),
  calciumMgDl: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
    Schema.isLessThanOrEqualTo(30),
  ),
  pao2MmHg: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
    Schema.isLessThanOrEqualTo(800),
  ),
  baseDeficitMEqL: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
    Schema.isLessThanOrEqualTo(50),
  ),
  fluidSequestrationLiters: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
    Schema.isLessThanOrEqualTo(50),
  ),
});

export const ransonResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    score: Schema.Finite.check(Schema.isInt())
      .check(Schema.isGreaterThanOrEqualTo(0))
      .check(Schema.isLessThanOrEqualTo(11)),
    riskBand: Schema.Literals(["low", "increased", "high", "very-high"]),
    historicalMortalityEstimate: Schema.String,
  }),
);

export type RansonInput = typeof ransonInputSchema.Type;
export type RansonResult = typeof ransonResultSchema.Type;
