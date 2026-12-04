import { Schema } from "effect";
import { clinicalInterpretationSchema } from "./schema";

export const simpleResultToneSchema = Schema.Literals([
  "neutral",
  "sage",
  "periwinkle",
  "rose",
  "warning",
  "danger",
  "info",
  "success",
]);

export const simpleResultItemSchema = Schema.Struct({
  label: Schema.String,
  value: Schema.Union([Schema.String, Schema.Finite]),
  unit: Schema.optional(Schema.String),
});

export const simpleBreakdownItemSchema = simpleResultItemSchema.pipe(
  Schema.fieldsAssign({
    points: Schema.optional(Schema.Finite),
  }),
);

export const simpleCalculatorResultSchema = Schema.Struct({
  title: Schema.String,
  value: Schema.Union([Schema.String, Schema.Finite]),
  score: Schema.optional(Schema.NullOr(Schema.Finite)),
  unit: Schema.optional(Schema.String),
  tone: simpleResultToneSchema,
  interpretation: clinicalInterpretationSchema,
  metrics: Schema.optional(Schema.Array(simpleResultItemSchema)),
  breakdown: Schema.optional(Schema.Array(simpleBreakdownItemSchema)),
});

export type SimpleResultTone = typeof simpleResultToneSchema.Type;
export type SimpleResultItem = typeof simpleResultItemSchema.Type;
export type SimpleBreakdownItem = typeof simpleBreakdownItemSchema.Type;
export type SimpleCalculatorResult = typeof simpleCalculatorResultSchema.Type;
