import { Schema, Struct } from "effect";
import { simpleCalculatorResultSchema } from "../../../shared/clinical/index";

const frequency = Schema.Finite.check(Schema.isInt())
  .check(Schema.isGreaterThanOrEqualTo(0))
  .check(Schema.isLessThanOrEqualTo(3));

export const phq9CompleteInputSchema = Schema.Struct({
  interest: frequency,
  mood: frequency,
  sleep: frequency,
  energy: frequency,
  appetite: frequency,
  selfWorth: frequency,
  concentration: frequency,
  psychomotor: frequency,
  selfHarm: frequency,
  functionalImpact: Schema.optional(frequency),
});

export const phq9InputSchema = phq9CompleteInputSchema.mapFields(Struct.map(Schema.optional));

export type Phq9Input = typeof phq9InputSchema.Type;

export const phq9ResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    score: Schema.NullOr(
      Schema.Finite.check(Schema.isInt())
        .check(Schema.isGreaterThanOrEqualTo(0))
        .check(Schema.isLessThanOrEqualTo(27)),
    ),
    severityBand: Schema.NullOr(
      Schema.Literals(["minimal", "mild", "moderate", "moderately-severe", "severe"]),
    ),
    brazilianScreenPositive: Schema.NullOr(Schema.Boolean),
    originalScreenPositive: Schema.NullOr(Schema.Boolean),
    itemNineStatus: Schema.Literals(["unanswered", "negative", "positive"]),
  }),
);
