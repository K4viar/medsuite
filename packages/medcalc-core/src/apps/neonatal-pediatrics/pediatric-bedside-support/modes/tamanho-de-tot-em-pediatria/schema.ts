import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../../../shared/clinical/index";

export const pediatricEtTubeInputSchema = Schema.Struct({
  ageYears: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(2)).check(
    Schema.isLessThanOrEqualTo(12),
  ),
});

export const pediatricEtTubeResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    uncuffedInternalDiameterMm: Schema.Finite,
    cuffedInternalDiameterMm: Schema.Finite,
    oralDepthCm: Schema.Finite,
    uncuffedCalculatedDiameterMm: Schema.Finite,
    cuffedCalculatedDiameterMm: Schema.Finite,
  }),
);

export type PediatricEtTubeInput = typeof pediatricEtTubeInputSchema.Type;
export type PediatricEtTubeResult = typeof pediatricEtTubeResultSchema.Type;
