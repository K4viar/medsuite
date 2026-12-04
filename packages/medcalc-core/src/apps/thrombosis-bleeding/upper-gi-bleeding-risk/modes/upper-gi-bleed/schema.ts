import { Schema } from "effect";
import { clinicalInterpretationSchema } from "../../../../../shared/clinical/index";

const bunSchema = Schema.Union([
  Schema.Struct({
    value: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
      Schema.isLessThanOrEqualTo(300),
    ),
    unit: Schema.Literal("bun-mg-dl"),
  }),
  Schema.Struct({
    value: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
      Schema.isLessThanOrEqualTo(900),
    ),
    unit: Schema.Literal("urea-mg-dl"),
  }),
  Schema.Struct({
    value: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
      Schema.isLessThanOrEqualTo(150),
    ),
    unit: Schema.Literal("urea-mmol-l"),
  }),
]).annotate({ formDiscriminator: "unit" });

export const upperGiBleedInputSchema = Schema.Struct({
  ageYears: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(18))
    .check(Schema.isLessThanOrEqualTo(130)),
  bun: bunSchema,
  hemoglobin: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(1)).check(
    Schema.isLessThanOrEqualTo(25),
  ),
  sex: Schema.Literals(["male", "female"]),
  systolicBloodPressure: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(40)).check(
    Schema.isLessThanOrEqualTo(300),
  ),
  pulse: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(20)).check(
    Schema.isLessThanOrEqualTo(250),
  ),
  melena: Schema.Boolean,
  syncope: Schema.Boolean,
  hepaticDisease: Schema.Boolean,
  cardiacFailure: Schema.Boolean,
});

export type UpperGiBleedInput = typeof upperGiBleedInputSchema.Type;

export const upperGiBleedResultSchema = Schema.Struct({
  score: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(0))
    .check(Schema.isLessThanOrEqualTo(23)),
  riskBand: Schema.Literals(["very-low", "higher-risk"]),
  components: Schema.Struct({
    bun: Schema.Finite.check(Schema.isInt()),
    hemoglobin: Schema.Finite.check(Schema.isInt()),
    systolicBloodPressure: Schema.Finite.check(Schema.isInt()),
    pulse: Schema.Finite.check(Schema.isInt()),
    melena: Schema.Finite.check(Schema.isInt()),
    syncope: Schema.Finite.check(Schema.isInt()),
    hepaticDisease: Schema.Finite.check(Schema.isInt()),
    cardiacFailure: Schema.Finite.check(Schema.isInt()),
  }),
  bunUreaMmolL: Schema.Finite,
  interpretation: clinicalInterpretationSchema,
});

export type UpperGiBleedResult = typeof upperGiBleedResultSchema.Type;
