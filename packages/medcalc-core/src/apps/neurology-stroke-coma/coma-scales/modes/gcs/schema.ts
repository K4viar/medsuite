import { Schema } from "effect";
import { clinicalInterpretationSchema } from "../../../../../shared/clinical/index";

export const gcsEyeSchema = Schema.Union([
  Schema.Literal(1),
  Schema.Literal(2),
  Schema.Literal(3),
  Schema.Literal(4),
  Schema.Literal("not-testable"),
]);

export const gcsVerbalSchema = Schema.Union([
  Schema.Literal(1),
  Schema.Literal(2),
  Schema.Literal(3),
  Schema.Literal(4),
  Schema.Literal(5),
  Schema.Literal("intubated"),
  Schema.Literal("not-testable"),
]);

export const gcsMotorSchema = Schema.Union([
  Schema.Literal(1),
  Schema.Literal(2),
  Schema.Literal(3),
  Schema.Literal(4),
  Schema.Literal(5),
  Schema.Literal(6),
  Schema.Literal("not-testable"),
]);

export const gcsInputSchema = Schema.Struct({
  eye: gcsEyeSchema,
  verbal: gcsVerbalSchema,
  motor: gcsMotorSchema,
});

export type GcsInput = typeof gcsInputSchema.Type;

const gcsComponentSchema = Schema.Struct({
  score: Schema.NullOr(Schema.Finite.check(Schema.isInt())),
  label: Schema.String,
  testable: Schema.Boolean,
  notation: Schema.String,
});

export const gcsResultSchema = Schema.Struct({
  totalScore: Schema.NullOr(
    Schema.Finite.check(Schema.isInt())
      .check(Schema.isGreaterThanOrEqualTo(3))
      .check(Schema.isLessThanOrEqualTo(15)),
  ),
  isComplete: Schema.Boolean,
  components: Schema.Struct({
    eye: gcsComponentSchema,
    verbal: gcsComponentSchema,
    motor: gcsComponentSchema,
  }),
  notation: Schema.String,
  interpretation: clinicalInterpretationSchema,
});

export type GcsResult = typeof gcsResultSchema.Type;
