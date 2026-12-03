import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../shared/clinical/index";

export const sicInputSchema = Schema.Struct({
  plateletCount10e9L: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
    Schema.isLessThanOrEqualTo(2000),
  ),
  inr: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0.5)).check(
    Schema.isLessThanOrEqualTo(20),
  ),
  sofaScore: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(0))
    .check(Schema.isLessThanOrEqualTo(16)),
});

export const sicResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    score: Schema.Finite,
    coagulationSubscore: Schema.Finite,
    isSic: Schema.Boolean,
  }),
);

export type SicInput = typeof sicInputSchema.Type;
export type SicResult = typeof sicResultSchema.Type;
