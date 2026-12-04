import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../../../shared/clinical/index";

export const maddreySeveritySchema = Schema.Literals(["below-cutoff", "severe"]);

export const maddreyInputSchema = Schema.Struct({
  patientPtSeconds: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0.1)).check(
    Schema.isLessThanOrEqualTo(200),
  ),
  controlPtSeconds: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0.1)).check(
    Schema.isLessThanOrEqualTo(200),
  ),
  bilirubinMgDl: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0.1)).check(
    Schema.isLessThanOrEqualTo(100),
  ),
});

export const maddreyResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    score: Schema.Finite,
    ptDifferenceSeconds: Schema.Finite,
    severityBand: maddreySeveritySchema,
  }),
);

export type MaddreyInput = typeof maddreyInputSchema.Type;
export type MaddreyResult = typeof maddreyResultSchema.Type;
export type MaddreySeverity = typeof maddreySeveritySchema.Type;
