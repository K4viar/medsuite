import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../../../shared/clinical/index";

export const das28CrpActivityBandSchema = Schema.Literals(["remission", "low", "moderate", "high"]);

export const das28CrpInputSchema = Schema.Struct({
  tenderJointCount28: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(0))
    .check(Schema.isLessThanOrEqualTo(28)),
  swollenJointCount28: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(0))
    .check(Schema.isLessThanOrEqualTo(28)),
  crpMgL: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)),
  patientGlobalMm: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
    Schema.isLessThanOrEqualTo(100),
  ),
});

export const das28CrpResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    value: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)),
    score: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)),
    activityBand: das28CrpActivityBandSchema,
  }),
);

export type Das28CrpActivityBand = typeof das28CrpActivityBandSchema.Type;
export type Das28CrpInput = typeof das28CrpInputSchema.Type;
export type Das28CrpResult = typeof das28CrpResultSchema.Type;
