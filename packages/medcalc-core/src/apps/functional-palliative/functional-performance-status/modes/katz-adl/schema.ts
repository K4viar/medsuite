import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../../../shared/clinical/index";

const independence = Schema.Literals([0, 1]).annotate({ formLiteralValues: true });

export const katzAdlInputSchema = Schema.Struct({
  bathing: independence,
  dressing: independence,
  toileting: independence,
  transferring: independence,
  continence: independence,
  feeding: independence,
});

export type KatzAdlInput = typeof katzAdlInputSchema.Type;

export const katzAdlResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    score: Schema.Finite.check(Schema.isInt())
      .check(Schema.isGreaterThanOrEqualTo(0))
      .check(Schema.isLessThanOrEqualTo(6)),
    dependentCount: Schema.Finite.check(Schema.isInt())
      .check(Schema.isGreaterThanOrEqualTo(0))
      .check(Schema.isLessThanOrEqualTo(6)),
    functionalBand: Schema.NullOr(Schema.Literals(["severe", "moderate", "full-function"])),
  }),
);
