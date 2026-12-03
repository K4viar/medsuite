import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../../../shared/clinical/index";

const basic = Schema.Literals([0, 5]).annotate({ formLiteralValues: true });
const assisted = Schema.Literals([0, 5, 10]).annotate({ formLiteralValues: true });
const mobility = Schema.Literals([0, 5, 10, 15]).annotate({ formLiteralValues: true });

export const barthelIndexInputSchema = Schema.Struct({
  feeding: assisted,
  transfer: mobility,
  grooming: basic,
  toilet: assisted,
  bathing: basic,
  mobility: mobility,
  stairs: assisted,
  dressing: assisted,
  bowel: assisted,
  bladder: assisted,
});

export type BarthelIndexInput = typeof barthelIndexInputSchema.Type;

export const barthelIndexResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    score: Schema.Finite.check(Schema.isInt())
      .check(Schema.isGreaterThanOrEqualTo(0))
      .check(Schema.isLessThanOrEqualTo(100))
      .check(Schema.isMultipleOf(5)),
    dependencyBand: Schema.Literals(["no-points", "assistance", "independent"]),
  }),
);
