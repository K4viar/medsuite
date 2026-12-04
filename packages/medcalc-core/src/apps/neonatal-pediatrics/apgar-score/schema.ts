import { Schema } from "effect";
import { clinicalInterpretationSchema } from "../../../shared/clinical/index";

export const apgarMinuteSchema = Schema.Union([
  Schema.Literal(1),
  Schema.Literal(5),
  Schema.Literal(10),
  Schema.Literal(15),
  Schema.Literal(20),
]);

export const apgarComponentSchema = Schema.Union([
  Schema.Literal(0),
  Schema.Literal(1),
  Schema.Literal(2),
]);

export const apgarInputSchema = Schema.Struct({
  timeMinute: apgarMinuteSchema,
  appearance: apgarComponentSchema,
  pulse: apgarComponentSchema,
  grimace: apgarComponentSchema,
  activity: apgarComponentSchema,
  respiration: apgarComponentSchema,
});

export type ApgarScoreInput = typeof apgarInputSchema.Type;

export const apgarResultSchema = Schema.Struct({
  totalScore: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(0))
    .check(Schema.isLessThanOrEqualTo(10)),
  timeMinute: apgarMinuteSchema,
  components: Schema.Struct({
    appearance: Schema.Finite.check(Schema.isInt())
      .check(Schema.isGreaterThanOrEqualTo(0))
      .check(Schema.isLessThanOrEqualTo(2)),
    pulse: Schema.Finite.check(Schema.isInt())
      .check(Schema.isGreaterThanOrEqualTo(0))
      .check(Schema.isLessThanOrEqualTo(2)),
    grimace: Schema.Finite.check(Schema.isInt())
      .check(Schema.isGreaterThanOrEqualTo(0))
      .check(Schema.isLessThanOrEqualTo(2)),
    activity: Schema.Finite.check(Schema.isInt())
      .check(Schema.isGreaterThanOrEqualTo(0))
      .check(Schema.isLessThanOrEqualTo(2)),
    respiration: Schema.Finite.check(Schema.isInt())
      .check(Schema.isGreaterThanOrEqualTo(0))
      .check(Schema.isLessThanOrEqualTo(2)),
  }),
  interpretation: clinicalInterpretationSchema,
});

export type ApgarScoreResult = typeof apgarResultSchema.Type;
