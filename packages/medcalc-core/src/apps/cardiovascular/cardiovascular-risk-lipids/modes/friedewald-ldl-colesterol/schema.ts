import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../../../shared/clinical/index";

export const friedewaldInputSchema = Schema.Struct({
  totalCholesterolMgDl: Schema.Finite.check(Schema.isGreaterThan(0)).check(
    Schema.isLessThanOrEqualTo(1500),
  ),
  hdlMgDl: Schema.Finite.check(Schema.isGreaterThan(0)).check(Schema.isLessThanOrEqualTo(300)),
  triglyceridesMgDl: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
    Schema.isLessThanOrEqualTo(5000),
  ),
});

export const friedewaldResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    ldlMgDl: Schema.NullOr(Schema.Finite),
    vldlEstimateMgDl: Schema.NullOr(Schema.Finite),
    nonHdlMgDl: Schema.Finite,
    validByTriglycerides: Schema.Boolean,
  }),
);

export type FriedewaldInput = typeof friedewaldInputSchema.Type;
export type FriedewaldResult = typeof friedewaldResultSchema.Type;
