import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../shared/clinical/index";

export const tashSexSchema = Schema.Literals(["female", "male"]);
export const tashFractureSeveritySchema = Schema.Literals([
  "none",
  "openOrDislocatedFemur",
  "unstablePelvic",
]);

export const tashInputSchema = Schema.Struct({
  sex: tashSexSchema,
  systolicBpMmHg: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(30))
    .check(Schema.isLessThanOrEqualTo(260)),
  hemoglobinGdl: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(1)).check(
    Schema.isLessThanOrEqualTo(25),
  ),
  hasPositiveFast: Schema.Boolean,
  fractureSeverity: tashFractureSeveritySchema,
  heartRateBpm: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(20))
    .check(Schema.isLessThanOrEqualTo(260)),
  baseExcessMmolL: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(-40)).check(
    Schema.isLessThanOrEqualTo(20),
  ),
});

export const tashResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    score: Schema.Finite.check(Schema.isInt())
      .check(Schema.isGreaterThanOrEqualTo(0))
      .check(Schema.isLessThanOrEqualTo(28)),
    massiveTransfusionProbabilityPercent: Schema.Finite.check(
      Schema.isGreaterThanOrEqualTo(0),
    ).check(Schema.isLessThanOrEqualTo(100)),
  }),
);

export type TashFractureSeverity = typeof tashFractureSeveritySchema.Type;
export type TashInput = typeof tashInputSchema.Type;
export type TashResult = typeof tashResultSchema.Type;
export type TashSex = typeof tashSexSchema.Type;
