import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../shared/clinical/index";

export const cageInputSchema = Schema.Struct({
  cutDown: Schema.Boolean,
  annoyed: Schema.Boolean,
  guilty: Schema.Boolean,
  eyeOpener: Schema.Boolean,
});

export const cageResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    score: Schema.Finite.check(Schema.isInt())
      .check(Schema.isGreaterThanOrEqualTo(0))
      .check(Schema.isLessThanOrEqualTo(4)),
    isPositiveScreen: Schema.Boolean,
  }),
);

export type CageInput = typeof cageInputSchema.Type;
export type CageResult = typeof cageResultSchema.Type;
