import { Schema } from "effect";
import { clinicalInterpretationSchema } from "../../../../../shared/clinical/index";

export const renalDrugDosingInputSchema = Schema.Struct({
  ageYears: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(18))
    .check(Schema.isLessThanOrEqualTo(120)),
  sex: Schema.Literals(["male", "female"]),
  heightCm: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(120)).check(
    Schema.isLessThanOrEqualTo(230),
  ),
  weightKg: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(25)).check(
    Schema.isLessThanOrEqualTo(350),
  ),
  serumCreatinineMgDl: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0.1)).check(
    Schema.isLessThanOrEqualTo(30),
  ),
  indexedEgfr: Schema.optional(
    Schema.Finite.check(Schema.isGreaterThanOrEqualTo(1)).check(Schema.isLessThanOrEqualTo(200)),
  ),
  isPregnant: Schema.Boolean,
  hasUnstableCreatinine: Schema.Boolean,
  isReceivingKidneyReplacementTherapy: Schema.Boolean,
});

export type RenalDrugDosingInput = typeof renalDrugDosingInputSchema.Type;

const positiveFiniteNumberSchema = Schema.Finite.check(Schema.isGreaterThan(0));

export const renalDrugDosingResultSchema = Schema.Struct({
  idealBodyWeightKg: positiveFiniteNumberSchema.check(Schema.isLessThanOrEqualTo(150)),
  adjustedBodyWeightKg: Schema.NullOr(
    positiveFiniteNumberSchema.check(Schema.isLessThanOrEqualTo(350)),
  ),
  bodyMassIndex: positiveFiniteNumberSchema.check(Schema.isLessThanOrEqualTo(250)),
  bodySurfaceAreaM2: positiveFiniteNumberSchema.check(Schema.isLessThanOrEqualTo(5)),
  cockcroftGault: Schema.Struct({
    actualBodyWeight: positiveFiniteNumberSchema.check(Schema.isLessThanOrEqualTo(6000)),
    idealBodyWeight: positiveFiniteNumberSchema.check(Schema.isLessThanOrEqualTo(6000)),
    adjustedBodyWeight: Schema.NullOr(
      positiveFiniteNumberSchema.check(Schema.isLessThanOrEqualTo(6000)),
    ),
  }),
  nonIndexedEgfr: Schema.NullOr(positiveFiniteNumberSchema.check(Schema.isLessThanOrEqualTo(1000))),
  interpretation: clinicalInterpretationSchema,
});

export type RenalDrugDosingResult = typeof renalDrugDosingResultSchema.Type;
