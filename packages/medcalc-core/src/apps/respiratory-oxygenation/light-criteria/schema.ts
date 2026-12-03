import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../shared/clinical/index";

export const lightCriteriaInputSchema = Schema.Struct({
  pleuralProteinGdl: Schema.optional(Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0))),
  serumProteinGdl: Schema.optional(Schema.Finite.check(Schema.isGreaterThan(0))),
  pleuralLdhUL: Schema.optional(Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0))),
  serumLdhUL: Schema.optional(Schema.Finite.check(Schema.isGreaterThan(0))),
  serumLdhUlnUL: Schema.optional(Schema.Finite.check(Schema.isGreaterThan(0))),
  pleuralAlbuminGdl: Schema.optional(Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0))),
  serumAlbuminGdl: Schema.optional(Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0))),
  diuretics: Schema.optional(Schema.Boolean),
  suspectedHeartFailure: Schema.optional(Schema.Boolean),
});

export type LightCriteriaInput = typeof lightCriteriaInputSchema.Type;

export const lightCriteriaResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    pattern: Schema.Literals(["indeterminate", "transudate", "exudate"]),
    proteinCriterion: Schema.NullOr(Schema.Boolean),
    ldhRatioCriterion: Schema.NullOr(Schema.Boolean),
    ldhUlnCriterion: Schema.NullOr(Schema.Boolean),
    albuminSupportsPseudoexudate: Schema.NullOr(Schema.Boolean),
    proteinSupportsPseudoexudate: Schema.NullOr(Schema.Boolean),
  }),
);
