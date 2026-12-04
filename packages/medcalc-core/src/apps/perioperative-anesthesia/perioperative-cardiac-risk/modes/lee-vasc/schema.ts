import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../../../shared/clinical/index";

export const leeVascRiskBandSchema = Schema.Literals(["low", "intermediate", "high"]);
export const leeVascRiskPercentSchema = Schema.Union([
  Schema.Literal(2.6),
  Schema.Literal(3.5),
  Schema.Literal(6),
  Schema.Literal(6.6),
  Schema.Literal(8.9),
  Schema.Literal(14.3),
]);

export const leeVascInputSchema = Schema.Struct({
  ageYears: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(18))
    .check(Schema.isLessThanOrEqualTo(120)),
  hasCoronaryArteryDisease: Schema.Boolean,
  hasCongestiveHeartFailure: Schema.Boolean,
  hasCopd: Schema.Boolean,
  hasCreatinineGreaterThan1Point8MgDl: Schema.Boolean,
  hasEverSmoked: Schema.Boolean,
  hasInsulinDependentDiabetes: Schema.Boolean,
  hasLongTermBetaBlockerTherapy: Schema.Boolean,
  hasPriorCabgOrPci: Schema.Boolean,
});

export const leeVascResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    score: Schema.Finite.check(Schema.isInt())
      .check(Schema.isGreaterThanOrEqualTo(0))
      .check(Schema.isLessThanOrEqualTo(15)),
    riskBand: leeVascRiskBandSchema,
    cardiacComplicationRiskPercent: leeVascRiskPercentSchema,
  }),
);

export type LeeVascInput = typeof leeVascInputSchema.Type;
export type LeeVascResult = typeof leeVascResultSchema.Type;
export type LeeVascRiskBand = typeof leeVascRiskBandSchema.Type;
export type LeeVascRiskPercent = typeof leeVascRiskPercentSchema.Type;
