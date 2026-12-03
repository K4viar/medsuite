import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../shared/clinical/index";

export const estimatedBloodVolumeInputSchema = Schema.Struct({
  ageYears: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(18))
    .check(Schema.isLessThanOrEqualTo(130)),
  heightCm: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(100)).check(
    Schema.isLessThanOrEqualTo(260),
  ),
  weightKg: Schema.Finite.check(Schema.isGreaterThan(0)).check(Schema.isLessThanOrEqualTo(500)),
  sex: Schema.Literals(["female", "male"]),
});

export const estimatedBloodVolumeResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    bloodVolumeMl: Schema.Finite.check(Schema.isGreaterThan(0)),
    bloodVolumeL: Schema.Finite.check(Schema.isGreaterThan(0)),
    mlPerKg: Schema.Finite.check(Schema.isGreaterThan(0)),
    bodyMassIndex: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)),
  }),
);

export type EstimatedBloodVolumeInput = typeof estimatedBloodVolumeInputSchema.Type;
export type EstimatedBloodVolumeResult = typeof estimatedBloodVolumeResultSchema.Type;
