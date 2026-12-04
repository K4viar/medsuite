import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../../../shared/clinical/index";

export const paduaInputSchema = Schema.Struct({
  activeCancer: Schema.Boolean,
  previousVte: Schema.Boolean,
  reducedMobility: Schema.Boolean,
  thrombophilia: Schema.Boolean,
  recentTraumaOrSurgery: Schema.Boolean,
  ageYears: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(18))
    .check(Schema.isLessThanOrEqualTo(120)),
  heartOrRespFailure: Schema.Boolean,
  acuteMiOrStroke: Schema.Boolean,
  acuteInfectionOrRheum: Schema.Boolean,
  bmi: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(5)).check(Schema.isLessThanOrEqualTo(80)),
  hormonalTherapy: Schema.Boolean,
});

export const paduaResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    value: Schema.Finite.check(Schema.isInt())
      .check(Schema.isGreaterThanOrEqualTo(0))
      .check(Schema.isLessThanOrEqualTo(20)),
    score: Schema.Finite.check(Schema.isInt())
      .check(Schema.isGreaterThanOrEqualTo(0))
      .check(Schema.isLessThanOrEqualTo(20)),
    isHighRisk: Schema.Boolean,
  }),
);

export type PaduaInput = typeof paduaInputSchema.Type;
export type PaduaResult = typeof paduaResultSchema.Type;
