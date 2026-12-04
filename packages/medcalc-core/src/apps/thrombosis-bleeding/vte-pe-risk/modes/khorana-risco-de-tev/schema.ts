import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../../../shared/clinical/index";

export const khoranaCancerSiteSchema = Schema.Literals(["very-high-risk", "high-risk", "other"]);
export const khoranaRiskBandSchema = Schema.Literals(["low", "intermediate", "high"]);

export const khoranaInputSchema = Schema.Struct({
  isAdult: Schema.Literal(true),
  cancerSite: khoranaCancerSiteSchema,
  platelets10e9L: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
    Schema.isLessThanOrEqualTo(2000),
  ),
  hemoglobinGdl: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(2)).check(
    Schema.isLessThanOrEqualTo(25),
  ),
  usesEsa: Schema.Boolean,
  leukocytes10e9L: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
    Schema.isLessThanOrEqualTo(200),
  ),
  bmi: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(5)).check(Schema.isLessThanOrEqualTo(80)),
});

export const khoranaResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    score: Schema.Finite.check(Schema.isInt())
      .check(Schema.isGreaterThanOrEqualTo(0))
      .check(Schema.isLessThanOrEqualTo(6)),
    riskBand: khoranaRiskBandSchema,
  }),
);

export type KhoranaCancerSite = typeof khoranaCancerSiteSchema.Type;
export type KhoranaInput = typeof khoranaInputSchema.Type;
export type KhoranaResult = typeof khoranaResultSchema.Type;
