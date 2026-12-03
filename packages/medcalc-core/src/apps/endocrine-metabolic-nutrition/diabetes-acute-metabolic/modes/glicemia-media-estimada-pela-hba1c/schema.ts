import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../../../shared/clinical/index";

export const estimatedAverageGlucoseInputSchema = Schema.Struct({
  hba1cPercent: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(3)).check(
    Schema.isLessThanOrEqualTo(20),
  ),
});

export const estimatedAverageGlucoseResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    eAGMgDl: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)),
    eAGMmolL: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)),
  }),
);

export type EstimatedAverageGlucoseInput = typeof estimatedAverageGlucoseInputSchema.Type;
export type EstimatedAverageGlucoseResult = typeof estimatedAverageGlucoseResultSchema.Type;
