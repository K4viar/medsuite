import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../shared/clinical/index";

export const gelfInputSchema = Schema.Struct({
  hasAnyMassGreaterThan7Cm: Schema.Boolean,
  hasAtLeastThreeNodalSitesGreaterThan3Cm: Schema.Boolean,
  hasBsymptoms: Schema.Boolean,
  hasSymptomaticSplenomegaly: Schema.Boolean,
  hasCompressionOrOrganThreat: Schema.Boolean,
  hasPleuralOrPeritonealEffusion: Schema.Boolean,
  hasLeukemicPhase: Schema.Boolean,
  hasCytopenia: Schema.Boolean,
  hasElevatedLdhOrBeta2Microglobulin: Schema.Boolean,
});

export const gelfResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    criteriaCount: Schema.Finite.check(Schema.isInt())
      .check(Schema.isGreaterThanOrEqualTo(0))
      .check(Schema.isLessThanOrEqualTo(9)),
    hasHighTumorBurden: Schema.Boolean,
  }),
);

export type GelfInput = typeof gelfInputSchema.Type;
export type GelfResult = typeof gelfResultSchema.Type;
