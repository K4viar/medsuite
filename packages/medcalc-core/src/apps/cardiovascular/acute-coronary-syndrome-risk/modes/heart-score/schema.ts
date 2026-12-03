import { Schema } from "effect";
import { clinicalInterpretationSchema } from "../../../../../shared/clinical/index";

const scoreComponentSchema = Schema.Literals([0, 1, 2]).annotate({ formLiteralValues: true });

export const heartScoreInputSchema = Schema.Struct({
  history: scoreComponentSchema,
  ecg: scoreComponentSchema,
  age: scoreComponentSchema,
  riskFactors: scoreComponentSchema,
  troponin: scoreComponentSchema,
});

export type HeartScoreInput = typeof heartScoreInputSchema.Type;

export const heartScoreRiskBandSchema = Schema.Literals(["low", "moderate", "high"]);

export const heartScoreRawResultSchema = Schema.Struct({
  score: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(0))
    .check(Schema.isLessThanOrEqualTo(10)),
  riskBand: heartScoreRiskBandSchema,
  components: Schema.Struct({
    history: scoreComponentSchema,
    ecg: scoreComponentSchema,
    age: scoreComponentSchema,
    riskFactors: scoreComponentSchema,
    troponin: scoreComponentSchema,
  }),
});

export type HeartScoreRawResult = typeof heartScoreRawResultSchema.Type;

export const heartScoreResultSchema = heartScoreRawResultSchema.pipe(
  Schema.fieldsAssign({
    interpretation: clinicalInterpretationSchema,
  }),
);

export type HeartScoreResult = typeof heartScoreResultSchema.Type;
