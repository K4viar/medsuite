import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../../../shared/clinical/index";

export const nafldFibrosisBandSchema = Schema.Literals(["low", "indeterminate", "high"]);

export const nafldGlycemicStatusSchema = Schema.Literals([
  "normal",
  "impaired-fasting-glucose",
  "type2-diabetes",
]);

export const nafldFibrosisInputSchema = Schema.Struct({
  hasCompatibleMasldContext: Schema.Boolean,
  ageYears: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(18))
    .check(Schema.isLessThanOrEqualTo(120)),
  bmiKgM2: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(10)).check(
    Schema.isLessThanOrEqualTo(80),
  ),
  glycemicStatus: nafldGlycemicStatusSchema,
  astUL: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(1)).check(
    Schema.isLessThanOrEqualTo(5000),
  ),
  altUL: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(1)).check(
    Schema.isLessThanOrEqualTo(5000),
  ),
  platelets10e9L: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(1)).check(
    Schema.isLessThanOrEqualTo(2000),
  ),
  albuminGdl: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0.1)).check(
    Schema.isLessThanOrEqualTo(8),
  ),
});

export const nafldFibrosisResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    value: Schema.Finite,
    score: Schema.Finite,
    riskBand: nafldFibrosisBandSchema,
    isAccuracyLimited: Schema.Boolean,
  }),
);

export type NafldFibrosisBand = typeof nafldFibrosisBandSchema.Type;
export type NafldGlycemicStatus = typeof nafldGlycemicStatusSchema.Type;
export type NafldFibrosisInput = typeof nafldFibrosisInputSchema.Type;
export type NafldFibrosisResult = typeof nafldFibrosisResultSchema.Type;
