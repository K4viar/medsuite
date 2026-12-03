import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../../../shared/clinical/index";

export const crusadeSexSchema = Schema.Literals(["male", "female"]);
export const crusadeRiskBandSchema = Schema.Literals([
  "very-low",
  "low",
  "moderate",
  "high",
  "very-high",
]);

export const crusadeInputSchema = Schema.Struct({
  hematocritPercent: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(10)).check(
    Schema.isLessThanOrEqualTo(70),
  ),
  creatinineClearanceMlMin: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
    Schema.isLessThanOrEqualTo(250),
  ),
  heartRateBpm: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(20)).check(
    Schema.isLessThanOrEqualTo(250),
  ),
  sex: crusadeSexSchema,
  hasChfSignsAtPresentation: Schema.Boolean,
  hasPriorVascularDisease: Schema.Boolean,
  hasDiabetes: Schema.Boolean,
  systolicBpMmHg: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(40)).check(
    Schema.isLessThanOrEqualTo(300),
  ),
});

export const crusadeResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    score: Schema.Finite.check(Schema.isInt())
      .check(Schema.isGreaterThanOrEqualTo(1))
      .check(Schema.isLessThanOrEqualTo(100)),
    riskBand: crusadeRiskBandSchema,
    majorBleedingRiskPercent: Schema.Finite.check(Schema.isGreaterThan(0)).check(
      Schema.isLessThanOrEqualTo(100),
    ),
  }),
);

export type CrusadeInput = typeof crusadeInputSchema.Type;
export type CrusadeResult = typeof crusadeResultSchema.Type;
export type CrusadeRiskBand = typeof crusadeRiskBandSchema.Type;
export type CrusadeSex = typeof crusadeSexSchema.Type;
