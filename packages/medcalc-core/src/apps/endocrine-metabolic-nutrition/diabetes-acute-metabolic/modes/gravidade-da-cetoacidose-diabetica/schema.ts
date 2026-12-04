import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../../../shared/clinical/index";

export const dkaMentalStatusSchema = Schema.Literals(["alert", "drowsy", "stupor-coma"]);
export const dkaSeverityClassificationSchema = Schema.Literals(["mild", "moderate", "severe"]);

export const dkaSeverityInputSchema = Schema.Struct({
  isAdult: Schema.Boolean,
  hasKnownDiabetes: Schema.Boolean,
  glucoseMgDl: Schema.optional(
    Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(Schema.isLessThanOrEqualTo(2000)),
  ),
  betaHydroxybutyrateMmolL: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
    Schema.isLessThanOrEqualTo(20),
  ),
  venousPh: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(6.5)).check(
    Schema.isLessThanOrEqualTo(7.8),
  ),
  bicarbonateMmolL: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
    Schema.isLessThanOrEqualTo(40),
  ),
  mentalStatus: dkaMentalStatusSchema,
});

export const dkaSeverityResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    severityIndex: Schema.Finite.check(Schema.isInt())
      .check(Schema.isGreaterThanOrEqualTo(1))
      .check(Schema.isLessThanOrEqualTo(3)),
    classification: dkaSeverityClassificationSchema,
  }),
);

export type DkaMentalStatus = typeof dkaMentalStatusSchema.Type;
export type DkaSeverityClassification = typeof dkaSeverityClassificationSchema.Type;
export type DkaSeverityInput = typeof dkaSeverityInputSchema.Type;
export type DkaSeverityResult = typeof dkaSeverityResultSchema.Type;
