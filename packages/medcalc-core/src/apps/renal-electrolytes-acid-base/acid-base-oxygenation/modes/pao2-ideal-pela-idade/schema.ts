import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../../../shared/clinical/index";

export const idealPao2InputSchema = Schema.Struct({
  ageYears: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(18)).check(
    Schema.isLessThanOrEqualTo(120),
  ),
});

export const idealPao2ResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    expectedPao2MmHg: Schema.Finite,
  }),
);

export type IdealPao2Input = typeof idealPao2InputSchema.Type;
export type IdealPao2Result = typeof idealPao2ResultSchema.Type;
