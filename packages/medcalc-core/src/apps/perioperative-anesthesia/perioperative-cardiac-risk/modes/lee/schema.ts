import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../../../shared/clinical/index";

export const leeRiskClassSchema = Schema.Literals(["I", "II", "III", "IV"]);
export const leeRiskPercentSchema = Schema.Union([
  Schema.Literal(0.4),
  Schema.Literal(0.9),
  Schema.Literal(6.6),
  Schema.Literal(11),
]);

export const leeInputSchema = Schema.Struct({
  hasHighRiskSurgery: Schema.Boolean,
  hasIschemicHeartDisease: Schema.Boolean,
  hasCongestiveHeartFailure: Schema.Boolean,
  hasCerebrovascularDisease: Schema.Boolean,
  hasInsulinTherapyForDiabetes: Schema.Boolean,
  hasCreatinineGreaterThan2MgDl: Schema.Boolean,
});

export const leeResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    score: Schema.Finite.check(Schema.isInt())
      .check(Schema.isGreaterThanOrEqualTo(0))
      .check(Schema.isLessThanOrEqualTo(6)),
    riskClass: leeRiskClassSchema,
    majorCardiacComplicationRiskPercent: leeRiskPercentSchema,
  }),
);

export type LeeInput = typeof leeInputSchema.Type;
export type LeeResult = typeof leeResultSchema.Type;
export type LeeRiskClass = typeof leeRiskClassSchema.Type;
export type LeeRiskPercent = typeof leeRiskPercentSchema.Type;
