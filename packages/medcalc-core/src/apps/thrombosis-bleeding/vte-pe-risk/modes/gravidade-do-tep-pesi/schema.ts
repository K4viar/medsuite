import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../../../shared/clinical/index";

export const pesiSexSchema = Schema.Literals(["female", "male"]);
export const pesiRiskClassSchema = Schema.Literals(["I", "II", "III", "IV", "V"]);

export const pesiInputSchema = Schema.Struct({
  ageYears: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(18))
    .check(Schema.isLessThanOrEqualTo(120)),
  sex: pesiSexSchema,
  cancer: Schema.Boolean,
  heartFailure: Schema.Boolean,
  chronicLungDisease: Schema.Boolean,
  heartRate: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(20)).check(
    Schema.isLessThanOrEqualTo(260),
  ),
  systolicBp: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(40)).check(
    Schema.isLessThanOrEqualTo(300),
  ),
  respiratoryRate: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(4)).check(
    Schema.isLessThanOrEqualTo(80),
  ),
  temperatureC: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(25)).check(
    Schema.isLessThanOrEqualTo(45),
  ),
  alteredMentalStatus: Schema.Boolean,
  oxygenSaturationPercent: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(30)).check(
    Schema.isLessThanOrEqualTo(100),
  ),
});

export const pesiResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    score: Schema.Finite,
    riskClass: pesiRiskClassSchema,
  }),
);

export type PesiInput = typeof pesiInputSchema.Type;
export type PesiResult = typeof pesiResultSchema.Type;
