import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../shared/clinical/index";

export const phenytoinLevelInputSchema = Schema.Struct({
  ageYears: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(18))
    .check(Schema.isLessThanOrEqualTo(120)),
  measuredTotalLevelMcgMl: Schema.Finite.check(Schema.isGreaterThan(0)).check(
    Schema.isLessThanOrEqualTo(100),
  ),
  albuminGdl: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0.5)).check(
    Schema.isLessThanOrEqualTo(6),
  ),
  renalFailureOrUremia: Schema.Boolean,
  creatinineClearanceBelow20: Schema.optional(Schema.Boolean),
  hasHepaticDisease: Schema.Boolean,
  isPregnant: Schema.Boolean,
  isCriticallyIll: Schema.Boolean,
  hasProteinBindingDisplacerOrAlteration: Schema.Boolean,
}).check(
  Schema.makeFilter((input) =>
    !input.creatinineClearanceBelow20 || input.renalFailureOrUremia
      ? undefined
      : {
          path: ["renalFailureOrUremia"],
          issue: "A ClCr abaixo de 20 mL/min exige que o contexto renal seja informado.",
        },
  ),
);

export const phenytoinLevelBandSchema = Schema.Literals([
  "below-range",
  "therapeutic-range",
  "above-range",
  "free-level-required",
]);

export const phenytoinLevelResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    value: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
      Schema.isLessThanOrEqualTo(500),
    ),
    correctedLevelMcgMl: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
      Schema.isLessThanOrEqualTo(500),
    ),
    rawCorrectedLevelMcgMl: Schema.Finite.check(Schema.isGreaterThan(0)).check(
      Schema.isLessThanOrEqualTo(500),
    ),
    albuminCoefficient: Schema.NullOr(Schema.Finite),
    correctionApplied: Schema.Boolean,
    requiresFreeLevel: Schema.Boolean,
    levelBand: phenytoinLevelBandSchema,
  }),
);

export type PhenytoinLevelInput = typeof phenytoinLevelInputSchema.Type;
export type PhenytoinLevelBand = typeof phenytoinLevelBandSchema.Type;
export type PhenytoinLevelResult = typeof phenytoinLevelResultSchema.Type;
