import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../../../shared/clinical/index";

const variant = Schema.Literals(["revised", "simplified"]);

export const revisedGenevaInputSchema = Schema.Struct({
  variant,
  ageYears: Schema.optional(
    Schema.Finite.check(Schema.isInt()).check(Schema.isGreaterThanOrEqualTo(18)),
  ),
  heartRateBpm: Schema.optional(Schema.Finite.check(Schema.isInt()).check(Schema.isGreaterThan(0))),
  hemodynamicallyUnstable: Schema.optional(Schema.Boolean),
  previousVte: Schema.optional(Schema.Boolean),
  surgeryOrFracture: Schema.optional(Schema.Boolean),
  activeCancer: Schema.optional(Schema.Boolean),
  unilateralLegPain: Schema.optional(Schema.Boolean),
  hemoptysis: Schema.optional(Schema.Boolean),
  deepVeinPainAndEdema: Schema.optional(Schema.Boolean),
});

export type RevisedGenevaInput = typeof revisedGenevaInputSchema.Type;

export const revisedGenevaResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    status: Schema.Literals(["scored", "incomplete", "unstable"]),
    variant,
    score: Schema.NullOr(Schema.Finite.check(Schema.isInt())),
    threeTier: Schema.NullOr(
      Schema.Literals([
        "revised-low",
        "revised-intermediate",
        "revised-high",
        "simplified-low",
        "simplified-intermediate",
        "simplified-high",
      ]),
    ),
    twoTier: Schema.NullOr(
      Schema.Literals([
        "revised-unlikely",
        "revised-likely",
        "simplified-unlikely",
        "simplified-likely",
      ]),
    ),
  }),
);
