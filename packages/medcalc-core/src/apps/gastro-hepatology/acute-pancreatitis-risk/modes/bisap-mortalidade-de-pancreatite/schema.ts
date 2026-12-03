import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../../../shared/clinical/index";

export const bisapInputSchema = Schema.Struct({
  bunMgDl: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
    Schema.isLessThanOrEqualTo(250),
  ),
  alteredMentalStatus: Schema.Boolean,
  sirsCriteriaCount: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(0))
    .check(Schema.isLessThanOrEqualTo(4)),
  ageYears: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(18))
    .check(Schema.isLessThanOrEqualTo(120)),
  pleuralEffusion: Schema.Boolean,
});

export const bisapResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    score: Schema.Finite.check(Schema.isInt())
      .check(Schema.isGreaterThanOrEqualTo(0))
      .check(Schema.isLessThanOrEqualTo(5)),
    isHighRisk: Schema.Boolean,
    validationCohortMortalityPercent: Schema.Finite,
  }),
);

export type BisapInput = typeof bisapInputSchema.Type;
export type BisapResult = typeof bisapResultSchema.Type;
