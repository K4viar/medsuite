import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../shared/clinical/index";

const subscale = Schema.Finite.check(Schema.isInt())
  .check(Schema.isGreaterThanOrEqualTo(1))
  .check(Schema.isLessThanOrEqualTo(4));

export const bradenScaleInputSchema = Schema.Struct({
  sensoryPerception: subscale,
  moisture: subscale,
  activity: subscale,
  mobility: subscale,
  nutrition: subscale,
  frictionShear: subscale.check(Schema.isLessThanOrEqualTo(3)),
});

export type BradenScaleInput = typeof bradenScaleInputSchema.Type;

export const bradenScaleResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    score: Schema.Finite.check(Schema.isInt())
      .check(Schema.isGreaterThanOrEqualTo(6))
      .check(Schema.isLessThanOrEqualTo(23)),
    riskBand: Schema.Literals(["very-high", "high", "moderate", "low", "no-risk-identified"]),
  }),
);
