import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../../../shared/clinical/index";

export const maggicSexSchema = Schema.Literals(["female", "male"]);
export const maggicNyhaClassSchema = Schema.Union([
  Schema.Literal(1),
  Schema.Literal(2),
  Schema.Literal(3),
  Schema.Literal(4),
]);

export const maggicInputSchema = Schema.Struct({
  ageYears: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(18))
    .check(Schema.isLessThanOrEqualTo(120)),
  ejectionFractionPercent: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(1)).check(
    Schema.isLessThanOrEqualTo(100),
  ),
  nyhaClass: maggicNyhaClassSchema,
  systolicBpMmHg: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(50)).check(
    Schema.isLessThanOrEqualTo(260),
  ),
  bmiKgM2: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(10)).check(
    Schema.isLessThanOrEqualTo(80),
  ),
  creatinineMgDl: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0.1)).check(
    Schema.isLessThanOrEqualTo(20),
  ),
  sex: maggicSexSchema,
  isCurrentSmoker: Schema.Boolean,
  hasDiabetes: Schema.Boolean,
  hasCopd: Schema.Boolean,
  hasHeartFailureDurationAtLeast18Months: Schema.Boolean,
  isTakingBetaBlocker: Schema.Boolean,
  isTakingAceiOrArb: Schema.Boolean,
});

export const maggicResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    score: Schema.Finite,
    riskGroup: Schema.Finite.check(Schema.isInt())
      .check(Schema.isGreaterThanOrEqualTo(1))
      .check(Schema.isLessThanOrEqualTo(6)),
    brazilianRiskBand: Schema.Literals(["low", "moderate", "high"]),
    oneYearMortalityPercent: Schema.optional(Schema.Finite),
    threeYearMortalityPercent: Schema.optional(Schema.Finite),
  }),
);

export type MaggicInput = typeof maggicInputSchema.Type;
export type MaggicResult = typeof maggicResultSchema.Type;
export type MaggicSex = typeof maggicSexSchema.Type;
