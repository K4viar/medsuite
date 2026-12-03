import { Schema } from "effect";
import { clinicalInterpretationSchema } from "../../../../../shared/clinical/index";

export const fetalBiometryInputSchema = Schema.Struct({
  gaWeeks: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(10))
    .check(Schema.isLessThanOrEqualTo(42)),
  gaDays: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(0))
    .check(Schema.isLessThanOrEqualTo(6)),
  measurements: Schema.Record(Schema.String, Schema.String),
});

export type FetalBiometryInput = typeof fetalBiometryInputSchema.Type;

export const fetalBiometryMeasurementResultSchema = Schema.Struct({
  id: Schema.String,
  label: Schema.String,
  unit: Schema.Literals(["mm", "g"]),
  value: Schema.Finite,
  mean: Schema.Finite,
  sd: Schema.Finite,
  sdScale: Schema.Literals(["measurement", "natural-log"]),
  zScore: Schema.Finite,
  percentile: Schema.Finite,
  isExtrapolated: Schema.Boolean,
  isOutOfRange: Schema.Boolean,
});

export const fetalBiometryRawResultSchema = Schema.Struct({
  gaWeeks: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(10))
    .check(Schema.isLessThanOrEqualTo(42)),
  gaDays: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(0))
    .check(Schema.isLessThanOrEqualTo(6)),
  totalMeasurements: Schema.Finite.check(Schema.isInt()).check(Schema.isGreaterThanOrEqualTo(0)),
  results: Schema.Array(fetalBiometryMeasurementResultSchema),
});

export const fetalMeasurementAssessmentSchema = Schema.Struct({
  zBand: Schema.Literals(["within", "outside", "extreme"]),
  growthBand: Schema.Literals(["none", "very-small", "small", "large"]),
  status: Schema.Literals([
    "out-of-range",
    "extreme-z",
    "abnormal-z",
    "small-growth",
    "large-growth",
    "extrapolated",
    "within",
  ]),
});
export type FetalMeasurementAssessment = typeof fetalMeasurementAssessmentSchema.Type;

export const fetalBiometryResultSchema = fetalBiometryRawResultSchema.pipe(
  Schema.fieldsAssign({
    results: Schema.Array(
      fetalBiometryMeasurementResultSchema.pipe(
        Schema.fieldsAssign({ assessment: fetalMeasurementAssessmentSchema }),
      ),
    ),
    interpretation: clinicalInterpretationSchema,
  }),
);

export type FetalBiometryResult = typeof fetalBiometryResultSchema.Type;
