import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../../../shared/clinical/index";

export const simplifiedPesiInputSchema = Schema.Struct({
  ageYears: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(18))
    .check(Schema.isLessThanOrEqualTo(120)),
  cancer: Schema.Boolean,
  chronicCardiopulmonaryDisease: Schema.Boolean,
  heartRate: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(20)).check(
    Schema.isLessThanOrEqualTo(260),
  ),
  systolicBp: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(40)).check(
    Schema.isLessThanOrEqualTo(300),
  ),
  oxygenSaturationPercent: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(30)).check(
    Schema.isLessThanOrEqualTo(100),
  ),
});

export const simplifiedPesiResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    score: Schema.Finite,
    isLowRisk: Schema.Boolean,
  }),
);

export type SimplifiedPesiInput = typeof simplifiedPesiInputSchema.Type;
export type SimplifiedPesiResult = typeof simplifiedPesiResultSchema.Type;
