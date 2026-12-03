import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../shared/clinical/index";

export const candidaScreeningResultSchema = Schema.Literals([
  "below-threshold",
  "at-or-above-threshold",
]);

export const candidaScoreInputSchema = Schema.Struct({
  isAdult: Schema.Boolean,
  isNonNeutropenic: Schema.Boolean,
  hasAtLeastSevenDaysInIcu: Schema.Boolean,
  isCandidaColonizationAssessed: Schema.Boolean,
  hasSevereSepsis: Schema.Boolean,
  hasSurgery: Schema.Boolean,
  hasMultifocalCandidaColonization: Schema.Boolean,
  hasTotalParenteralNutrition: Schema.Boolean,
});

export const candidaScoreResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    score: Schema.Finite,
    screeningResult: candidaScreeningResultSchema,
    isAtOrAboveThreshold: Schema.Boolean,
  }),
);

export type CandidaScoreInput = typeof candidaScoreInputSchema.Type;
export type CandidaScreeningResult = typeof candidaScreeningResultSchema.Type;
export type CandidaScoreResult = typeof candidaScoreResultSchema.Type;
