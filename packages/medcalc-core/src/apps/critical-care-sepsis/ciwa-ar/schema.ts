import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../shared/clinical/index";

const item = Schema.optional(
  Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(0))
    .check(Schema.isLessThanOrEqualTo(7)),
);

export const ciwaArInputSchema = Schema.Struct({
  nausea: item,
  tremor: item,
  sweating: item,
  anxiety: item,
  agitation: item,
  tactile: item,
  auditory: item,
  visual: item,
  headache: item,
  orientation: Schema.optional(
    Schema.Finite.check(Schema.isInt())
      .check(Schema.isGreaterThanOrEqualTo(0))
      .check(Schema.isLessThanOrEqualTo(4)),
  ),
  canCommunicate: Schema.optional(Schema.Boolean),
  delirium: Schema.optional(Schema.Boolean),
  seizure: Schema.optional(Schema.Boolean),
  newHallucinations: Schema.optional(Schema.Boolean),
});

export type CiwaArInput = typeof ciwaArInputSchema.Type;

export const ciwaArResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    status: Schema.Literals(["scored", "incomplete", "inapplicable"]),
    score: Schema.NullOr(Schema.Finite.check(Schema.isInt())),
    severityBand: Schema.NullOr(Schema.Literals(["mild", "moderate", "severe"])),
    urgentAssessment: Schema.Boolean,
  }),
);
