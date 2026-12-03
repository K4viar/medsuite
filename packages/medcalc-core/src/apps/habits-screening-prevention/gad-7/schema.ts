import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../shared/clinical/index";

const frequency = Schema.Finite.check(Schema.isInt())
  .check(Schema.isGreaterThanOrEqualTo(0))
  .check(Schema.isLessThanOrEqualTo(3));

export const gad7InputSchema = Schema.Struct({
  anxiety: frequency,
  controlWorry: frequency,
  excessiveWorry: frequency,
  relaxation: frequency,
  restlessness: frequency,
  irritability: frequency,
  fear: frequency,
  functionalImpact: Schema.optional(frequency),
});

export type Gad7Input = typeof gad7InputSchema.Type;

export const gad7ResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    score: Schema.Finite.check(Schema.isInt())
      .check(Schema.isGreaterThanOrEqualTo(0))
      .check(Schema.isLessThanOrEqualTo(21)),
    severityBand: Schema.Literals(["minimal", "mild", "moderate", "severe"]),
    suggestsFurtherEvaluation: Schema.Boolean,
  }),
);
