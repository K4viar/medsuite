import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../../../shared/clinical/index";

export const framinghamSexSchema = Schema.Literals(["male", "female"]);
export const framinghamRiskBandSchema = Schema.Literals(["low", "intermediate", "high"]);

export const framinghamInputSchema = Schema.Struct({
  sex: framinghamSexSchema,
  ageYears: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(30)).check(
    Schema.isLessThanOrEqualTo(74),
  ),
  totalCholesterolMgDl: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(100)).check(
    Schema.isLessThanOrEqualTo(405),
  ),
  hdlCholesterolMgDl: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(10)).check(
    Schema.isLessThanOrEqualTo(120),
  ),
  systolicBpMmHg: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(90)).check(
    Schema.isLessThanOrEqualTo(200),
  ),
  isTreatedForBloodPressure: Schema.Boolean,
  isSmoker: Schema.Boolean,
  hasDiabetes: Schema.Boolean,
});

export const framinghamResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    riskPercent: Schema.Finite,
    riskBand: framinghamRiskBandSchema,
    linearPredictor: Schema.Finite,
  }),
);

export type FraminghamInput = typeof framinghamInputSchema.Type;
export type FraminghamResult = typeof framinghamResultSchema.Type;
export type FraminghamRiskBand = typeof framinghamRiskBandSchema.Type;
export type FraminghamSex = typeof framinghamSexSchema.Type;
