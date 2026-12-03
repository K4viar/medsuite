import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../shared/clinical/index";

export const roxInputSchema = Schema.Struct({
  context: Schema.Literals(["adult-pneumonia-hfnc", "other"]),
  spo2Percent: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(50)).check(
    Schema.isLessThanOrEqualTo(100),
  ),
  fio2Percent: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(21)).check(
    Schema.isLessThanOrEqualTo(100),
  ),
  respiratoryRate: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(1)).check(
    Schema.isLessThanOrEqualTo(100),
  ),
  timeHours: Schema.Literals(["2", "6", "12"]),
});
export const roxBandSchema = Schema.Literals(["higher-risk", "indeterminate", "lower-risk"]);
export const roxResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    rox: Schema.Finite.check(Schema.isGreaterThan(0)),
    sfRatio: Schema.Finite.check(Schema.isGreaterThan(0)),
    band: roxBandSchema,
  }),
);
export type RoxInput = typeof roxInputSchema.Type;
export type RoxBand = typeof roxBandSchema.Type;
export type RoxResult = typeof roxResultSchema.Type;
