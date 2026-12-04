import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../../../shared/clinical/index";

export const aims65InputSchema = Schema.Struct({
  albuminGdl: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0.5)).check(
    Schema.isLessThanOrEqualTo(8),
  ),
  inr: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0.5)).check(
    Schema.isLessThanOrEqualTo(20),
  ),
  alteredMentalStatus: Schema.Boolean,
  systolicBp: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(40)).check(
    Schema.isLessThanOrEqualTo(300),
  ),
  ageYears: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(18))
    .check(Schema.isLessThanOrEqualTo(120)),
});

export const aims65ResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    score: Schema.Finite,
    hasElevatedMortalityRisk: Schema.Boolean,
  }),
);

export type Aims65Input = typeof aims65InputSchema.Type;
export type Aims65Result = typeof aims65ResultSchema.Type;
