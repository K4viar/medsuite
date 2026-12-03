import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../shared/clinical/index";

export const sanFranciscoSyncopeInputSchema = Schema.Struct({
  alteredMentalStatus: Schema.Boolean,
  alcoholOrDrugRelatedLossOfConsciousness: Schema.Boolean,
  definiteSeizure: Schema.Boolean,
  headTraumaRelatedLossOfConsciousness: Schema.Boolean,
  chfHistory: Schema.Boolean,
  hematocritPercent: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(5)).check(
    Schema.isLessThanOrEqualTo(70),
  ),
  abnormalEcg: Schema.Boolean,
  shortnessOfBreath: Schema.Boolean,
  systolicBp: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(40)).check(
    Schema.isLessThanOrEqualTo(300),
  ),
});

export const sanFranciscoSyncopeResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    score: Schema.Finite.check(Schema.isInt())
      .check(Schema.isGreaterThanOrEqualTo(0))
      .check(Schema.isLessThanOrEqualTo(5)),
    isHighRisk: Schema.Boolean,
    outcomeHorizonDays: Schema.Literal(7),
  }),
);

export type SanFranciscoSyncopeInput = typeof sanFranciscoSyncopeInputSchema.Type;
export type SanFranciscoSyncopeResult = typeof sanFranciscoSyncopeResultSchema.Type;
