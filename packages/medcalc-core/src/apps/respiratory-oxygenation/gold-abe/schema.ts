import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../shared/clinical/index";

const edition = Schema.Literals(["gold-2026", "pcdt-2025"]);
const symptomScale = Schema.Literals(["mmrc", "cat"]);

export const goldAbeInputSchema = Schema.Struct({
  edition: Schema.optional(edition),
  fev1FvcRatio: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
    Schema.isLessThanOrEqualTo(1),
  ),
  fev1PercentPredicted: Schema.optional(Schema.Finite.check(Schema.isGreaterThan(0))),
  moderateExacerbations: Schema.Finite.check(Schema.isInt()).check(
    Schema.isGreaterThanOrEqualTo(0),
  ),
  severeExacerbations: Schema.Finite.check(Schema.isInt()).check(Schema.isGreaterThanOrEqualTo(0)),
  symptomScale: Schema.optional(symptomScale),
  mmrc: Schema.optional(
    Schema.Finite.check(Schema.isInt())
      .check(Schema.isGreaterThanOrEqualTo(0))
      .check(Schema.isLessThanOrEqualTo(4)),
  ),
  cat: Schema.optional(
    Schema.Finite.check(Schema.isInt())
      .check(Schema.isGreaterThanOrEqualTo(0))
      .check(Schema.isLessThanOrEqualTo(40)),
  ),
});

export type GoldAbeInput = typeof goldAbeInputSchema.Type;

export const goldAbeResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    edition,
    meetsObstructionCriterion: Schema.Boolean,
    group: Schema.NullOr(Schema.Literals(["A", "B", "E"])),
    spirometricGrade: Schema.NullOr(Schema.Literals([1, 2, 3, 4])),
    symptomScaleUsed: Schema.NullOr(symptomScale),
    symptomScalesDisagree: Schema.Boolean,
  }),
);
