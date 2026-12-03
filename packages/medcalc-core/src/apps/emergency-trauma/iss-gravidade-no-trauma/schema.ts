import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../shared/clinical/index";

export const aisSeveritySchema = Schema.Union([
  Schema.Literal(0),
  Schema.Literal(1),
  Schema.Literal(2),
  Schema.Literal(3),
  Schema.Literal(4),
  Schema.Literal(5),
  Schema.Literal(6),
]);
export const issSeverityBandSchema = Schema.Literals([
  "none",
  "minor",
  "moderate",
  "severe",
  "very-severe",
  "maximum",
]);

export const issInputSchema = Schema.Struct({
  headNeckAis: aisSeveritySchema,
  faceAis: aisSeveritySchema,
  chestAis: aisSeveritySchema,
  abdomenPelvisAis: aisSeveritySchema,
  extremitiesPelvicGirdleAis: aisSeveritySchema,
  externalAis: aisSeveritySchema,
});

export const issResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    score: Schema.Finite.check(Schema.isInt())
      .check(Schema.isGreaterThanOrEqualTo(0))
      .check(Schema.isLessThanOrEqualTo(75)),
    severityBand: issSeverityBandSchema,
  }),
);

export type AisSeverity = typeof aisSeveritySchema.Type;
export type IssInput = typeof issInputSchema.Type;
export type IssResult = typeof issResultSchema.Type;
export type IssSeverityBand = typeof issSeverityBandSchema.Type;
