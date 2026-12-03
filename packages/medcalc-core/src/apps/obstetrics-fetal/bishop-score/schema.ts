import { Schema } from "effect";
import { clinicalInterpretationSchema } from "../../../shared/clinical/index";

export const bishopStationSchema = Schema.Union([
  Schema.Literal(-3),
  Schema.Literal(-2),
  Schema.Literal(-1),
  Schema.Literal(0),
  Schema.Literal(1),
  Schema.Literal(2),
]);

export const bishopConsistencySchema = Schema.Literals(["firm", "medium", "soft"]);
export const bishopPositionSchema = Schema.Literals(["posterior", "midposition", "anterior"]);

export const bishopInputSchema = Schema.Struct({
  dilationCm: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
    Schema.isLessThanOrEqualTo(10),
  ),
  effacementPercent: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
    Schema.isLessThanOrEqualTo(100),
  ),
  station: bishopStationSchema,
  consistency: bishopConsistencySchema,
  position: bishopPositionSchema,
});

export type BishopScoreInput = typeof bishopInputSchema.Type;

export const bishopResultSchema = Schema.Struct({
  totalScore: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(0))
    .check(Schema.isLessThanOrEqualTo(13)),
  components: Schema.Struct({
    dilation: Schema.Finite.check(Schema.isInt())
      .check(Schema.isGreaterThanOrEqualTo(0))
      .check(Schema.isLessThanOrEqualTo(3)),
    effacement: Schema.Finite.check(Schema.isInt())
      .check(Schema.isGreaterThanOrEqualTo(0))
      .check(Schema.isLessThanOrEqualTo(3)),
    station: Schema.Finite.check(Schema.isInt())
      .check(Schema.isGreaterThanOrEqualTo(0))
      .check(Schema.isLessThanOrEqualTo(3)),
    consistency: Schema.Finite.check(Schema.isInt())
      .check(Schema.isGreaterThanOrEqualTo(0))
      .check(Schema.isLessThanOrEqualTo(2)),
    position: Schema.Finite.check(Schema.isInt())
      .check(Schema.isGreaterThanOrEqualTo(0))
      .check(Schema.isLessThanOrEqualTo(2)),
  }),
  interpretation: clinicalInterpretationSchema,
});

export type BishopScoreResult = typeof bishopResultSchema.Type;
