import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../../../shared/clinical/index";

export const gwtgHfInputSchema = Schema.Struct({
  ageYears: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(18))
    .check(Schema.isLessThanOrEqualTo(120)),
  systolicBpMmHg: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(40)).check(
    Schema.isLessThanOrEqualTo(260),
  ),
  bloodUreaNitrogenMgDl: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
    Schema.isLessThanOrEqualTo(250),
  ),
  heartRateBpm: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(20)).check(
    Schema.isLessThanOrEqualTo(260),
  ),
  sodiumMEqL: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(110)).check(
    Schema.isLessThanOrEqualTo(180),
  ),
  hasCopd: Schema.Boolean,
  isBlackRace: Schema.Boolean,
});

export const gwtgHfResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    score: Schema.Finite.check(Schema.isInt())
      .check(Schema.isGreaterThanOrEqualTo(0))
      .check(Schema.isLessThanOrEqualTo(100)),
    mortalityRiskText: Schema.Literals([
      "<1%",
      "1-5%",
      ">5-10%",
      ">10-15%",
      ">15-20%",
      ">20-30%",
      ">30-40%",
      ">40-50%",
      ">50%",
    ]),
  }),
);

export type GwtgHfInput = typeof gwtgHfInputSchema.Type;
export type GwtgHfResult = typeof gwtgHfResultSchema.Type;
