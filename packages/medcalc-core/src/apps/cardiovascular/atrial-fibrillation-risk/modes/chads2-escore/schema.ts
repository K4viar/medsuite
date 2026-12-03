import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../../../shared/clinical/index";

export const chads2InputSchema = Schema.Struct({
  hasCongestiveHeartFailure: Schema.Boolean,
  hasHypertension: Schema.Boolean,
  ageAtLeast75: Schema.Boolean,
  hasDiabetes: Schema.Boolean,
  hasPriorStrokeOrTia: Schema.Boolean,
});

export const chads2ResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    score: Schema.Finite,
    annualStrokeRiskPercent: Schema.Finite,
  }),
);

export type Chads2Input = typeof chads2InputSchema.Type;
export type Chads2Result = typeof chads2ResultSchema.Type;
