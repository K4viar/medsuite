import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../../../shared/clinical/index";

export const goldmanRiskClassSchema = Schema.Literals(["I", "II", "III", "IV"]);
export const goldmanRiskPercentSchema = Schema.Union([
  Schema.Literal(1),
  Schema.Literal(7),
  Schema.Literal(14),
  Schema.Literal(78),
]);

export const goldmanInputSchema = Schema.Struct({
  ageYears: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(40))
    .check(Schema.isLessThanOrEqualTo(120)),
  hasS3GallopOrJvd: Schema.Boolean,
  hasMiWithinSixMonths: Schema.Boolean,
  hasMoreThanFivePvcsPerMinute: Schema.Boolean,
  hasNonSinusRhythmOrPacs: Schema.Boolean,
  hasEmergencyOperation: Schema.Boolean,
  hasIntraperitonealIntrathoracicOrAorticOperation: Schema.Boolean,
  hasImportantAorticStenosis: Schema.Boolean,
  hasPoorGeneralMedicalCondition: Schema.Boolean,
});

export const goldmanResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    score: Schema.Finite.check(Schema.isInt())
      .check(Schema.isGreaterThanOrEqualTo(0))
      .check(Schema.isLessThanOrEqualTo(53)),
    riskClass: goldmanRiskClassSchema,
    majorCardiacComplicationRiskPercent: goldmanRiskPercentSchema,
  }),
);

export type GoldmanInput = typeof goldmanInputSchema.Type;
export type GoldmanResult = typeof goldmanResultSchema.Type;
export type GoldmanRiskClass = typeof goldmanRiskClassSchema.Type;
export type GoldmanRiskPercent = typeof goldmanRiskPercentSchema.Type;
