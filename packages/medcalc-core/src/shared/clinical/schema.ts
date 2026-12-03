import { Schema } from "effect";
export const clinicalSeveritySchema = Schema.Literals([
  "none",
  "low",
  "moderate",
  "high",
  "critical",
]);

export const clinicalRecommendationLevelSchema = Schema.Literals([
  "none",
  "consider",
  "recommend",
  "urgent",
  "not-applicable",
]);

export const clinicalWarningSchema = Schema.Struct({
  level: Schema.Literals(["info", "caution", "danger"]),
  message: Schema.String,
});

export const clinicalInterpretationSchema = Schema.Struct({
  severity: clinicalSeveritySchema,
  summary: Schema.String,
  recommendationLevel: clinicalRecommendationLevelSchema,
  recommendations: Schema.Array(Schema.String).pipe(Schema.mutable),
  warnings: Schema.Array(clinicalWarningSchema).pipe(Schema.mutable),
});
