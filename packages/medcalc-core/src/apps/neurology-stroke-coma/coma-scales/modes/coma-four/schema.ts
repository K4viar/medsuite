import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../../../shared/clinical/index";

export const fourEyeSchema = Schema.Literals([
  "tracking",
  "openNoTracking",
  "opensToVoice",
  "opensToPain",
  "none",
  "not-testable",
]);
export const fourMotorSchema = Schema.Literals([
  "command",
  "localizes",
  "flexion",
  "extension",
  "none",
  "not-testable",
]);
export const fourBrainstemSchema = Schema.Literals([
  "allPresent",
  "onePupilFixed",
  "pupilOrCornealAbsent",
  "pupilAndCornealAbsent",
  "absentReflexes",
  "not-testable",
]);
export const fourRespirationSchema = Schema.Literals([
  "regularNotIntubated",
  "cheyneStokes",
  "irregularNotIntubated",
  "aboveVentilatorRate",
  "atVentilatorRateOrApnea",
  "not-testable",
]);

export const fourInputSchema = Schema.Struct({
  eye: fourEyeSchema,
  motor: fourMotorSchema,
  brainstem: fourBrainstemSchema,
  respiration: fourRespirationSchema,
});

export const fourResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    score: Schema.NullOr(
      Schema.Finite.check(Schema.isInt())
        .check(Schema.isGreaterThanOrEqualTo(0))
        .check(Schema.isLessThanOrEqualTo(16)),
    ),
    maxScore: Schema.Literal(16),
    isComplete: Schema.Boolean,
    notation: Schema.String,
  }),
);

export type FourInput = typeof fourInputSchema.Type;
export type FourResult = typeof fourResultSchema.Type;
