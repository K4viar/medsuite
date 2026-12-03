import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../../../shared/clinical/index";

export const cdaiSexSchema = Schema.Literals(["male", "female"]);
export const abdominalMassSchema = Schema.Literals(["none", "questionable", "definite"]);

export const cdaiInputSchema = Schema.Struct({
  isAdult: Schema.Boolean,
  liquidStoolsSevenDays: Schema.Finite.check(Schema.isInt()).check(
    Schema.isGreaterThanOrEqualTo(0),
  ),
  abdominalPainSevenDaySum: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(0))
    .check(Schema.isLessThanOrEqualTo(21)),
  wellbeingSevenDaySum: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(0))
    .check(Schema.isLessThanOrEqualTo(28)),
  complicationsCount: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(0))
    .check(Schema.isLessThanOrEqualTo(6)),
  hasAntidiarrhealUse: Schema.Boolean,
  abdominalMass: abdominalMassSchema,
  sex: cdaiSexSchema,
  hematocritPercent: Schema.Finite.check(Schema.isGreaterThan(0)).check(
    Schema.isLessThanOrEqualTo(100),
  ),
  currentWeightKg: Schema.Finite.check(Schema.isGreaterThan(0)),
  standardWeightKg: Schema.Finite.check(Schema.isGreaterThan(0)),
});

export const cdaiResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    score: Schema.Finite,
    activityBand: Schema.Literals(["remission", "mild", "moderate-severe", "severe"]),
  }),
);

export type CdaiInput = typeof cdaiInputSchema.Type;
export type CdaiResult = typeof cdaiResultSchema.Type;
export type AbdominalMass = typeof abdominalMassSchema.Type;
