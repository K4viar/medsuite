import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../shared/clinical/index";

export const masccBurdenSchema = Schema.Literals(["none-or-mild", "moderate", "severe"]);
export const masccRiskBandSchema = Schema.Literals(["low-risk", "high-risk"]);

export const masccInputSchema = Schema.Struct({
  ageYears: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(18))
    .check(Schema.isLessThanOrEqualTo(120)),
  burdenOfIllness: masccBurdenSchema,
  hasNoHypotension: Schema.Boolean,
  hasNoCopd: Schema.Boolean,
  hasSolidTumorOrNoPriorFungalInfection: Schema.Boolean,
  hasNoDehydration: Schema.Boolean,
  isOutpatientAtFeverOnset: Schema.Boolean,
});

export const masccResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    score: Schema.Finite.check(Schema.isInt())
      .check(Schema.isGreaterThanOrEqualTo(0))
      .check(Schema.isLessThanOrEqualTo(26)),
    riskBand: masccRiskBandSchema,
    isLowRisk: Schema.Boolean,
  }),
);

export type MasccBurden = typeof masccBurdenSchema.Type;
export type MasccInput = typeof masccInputSchema.Type;
export type MasccResult = typeof masccResultSchema.Type;
export type MasccRiskBand = typeof masccRiskBandSchema.Type;
