import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../../../shared/clinical/index";

export const bicarbonateClinicalContexts = [
  "acute-bicarbonate-loss",
  "other-severe-acute-acidemia",
  "aki-or-shock",
  "diabetic-ketoacidosis",
  "isolated-hyperkalemia",
  "chronic-kidney-disease",
  "toxicology",
] as const;

export const bicarbonateClinicalContextSchema = Schema.Literals(bicarbonateClinicalContexts);

export const bicarbonateReplacementInputSchema = Schema.Struct({
  isAdult: Schema.Boolean,
  clinicalContext: bicarbonateClinicalContextSchema,
  weightKg: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(20)).check(
    Schema.isLessThanOrEqualTo(300),
  ),
  bloodPh: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(6.5)).check(
    Schema.isLessThanOrEqualTo(7.8),
  ),
  paco2MmHg: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(5)).check(
    Schema.isLessThanOrEqualTo(100),
  ),
  currentBicarbonateMeqL: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(1)).check(
    Schema.isLessThanOrEqualTo(40),
  ),
});

export const bicarbonateReplacementResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    bicarbonateDeficitMeq: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
      Schema.isLessThanOrEqualTo(3_600),
    ),
    targetBicarbonateMeqL: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(1.5)).check(
      Schema.isLessThanOrEqualTo(30),
    ),
    deltaBicarbonateMeqL: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
      Schema.isLessThanOrEqualTo(30),
    ),
    calculatedBloodPh: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(6)).check(
      Schema.isLessThanOrEqualTo(8.8),
    ),
    distributionFactor: Schema.Literal(0.4),
    clinicalContext: bicarbonateClinicalContextSchema,
  }),
);

export type BicarbonateClinicalContext = typeof bicarbonateClinicalContextSchema.Type;
export type BicarbonateReplacementInput = typeof bicarbonateReplacementInputSchema.Type;
export type BicarbonateReplacementResult = typeof bicarbonateReplacementResultSchema.Type;
