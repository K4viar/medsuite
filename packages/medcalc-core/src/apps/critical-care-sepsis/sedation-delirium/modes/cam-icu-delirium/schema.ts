import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../../../shared/clinical/index";

export const unassessableRassScoreSchema = Schema.Union([Schema.Literal(-5), Schema.Literal(-4)]);
export const assessableRassScoreSchema = Schema.Union([
  Schema.Literal(-3),
  Schema.Literal(-2),
  Schema.Literal(-1),
  Schema.Literal(0),
  Schema.Literal(1),
  Schema.Literal(2),
  Schema.Literal(3),
  Schema.Literal(4),
]);
export const camIcuRassScoreSchema = Schema.Union([
  unassessableRassScoreSchema,
  assessableRassScoreSchema,
]);

const camIcuAssessableInputSchema = Schema.Struct({
  rassScore: assessableRassScoreSchema,
  hasAcuteChangeOrFluctuation: Schema.Boolean,
  saveAhaartErrorCount: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(0))
    .check(Schema.isLessThanOrEqualTo(10)),
  disorganizedThinkingErrorCount: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(0))
    .check(Schema.isLessThanOrEqualTo(5)),
});

const camIcuUnassessableInputSchema = Schema.Struct({
  rassScore: unassessableRassScoreSchema,
});

export const camIcuInputSchema = Schema.Union([
  camIcuUnassessableInputSchema,
  camIcuAssessableInputSchema,
]);

export const camIcuResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    assessmentStatus: Schema.Literals(["positive", "negative", "unable-to-assess"]),
    isCamIcuPositive: Schema.NullOr(Schema.Boolean),
    hasAlteredLevelOfConsciousness: Schema.NullOr(Schema.Boolean),
  }),
);

export type CamIcuRassScore = typeof camIcuRassScoreSchema.Type;
export type CamIcuInput = typeof camIcuInputSchema.Type;
export type CamIcuResult = typeof camIcuResultSchema.Type;
