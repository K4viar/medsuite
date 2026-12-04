import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../../../shared/clinical/index";

export const das28EsrActivityBandSchema = Schema.Literals(["remission", "low", "moderate", "high"]);

export const das28EsrInputSchema = Schema.Struct({
  tenderJointCount28: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(0))
    .check(Schema.isLessThanOrEqualTo(28)),
  swollenJointCount28: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(0))
    .check(Schema.isLessThanOrEqualTo(28)),
  esrMmH: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(1)),
  patientGlobalMm: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
    Schema.isLessThanOrEqualTo(100),
  ),
});

export const das28EsrResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    value: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)),
    score: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)),
    activityBand: das28EsrActivityBandSchema,
  }),
);

export type Das28EsrActivityBand = typeof das28EsrActivityBandSchema.Type;
export type Das28EsrInput = typeof das28EsrInputSchema.Type;
export type Das28EsrResult = typeof das28EsrResultSchema.Type;
