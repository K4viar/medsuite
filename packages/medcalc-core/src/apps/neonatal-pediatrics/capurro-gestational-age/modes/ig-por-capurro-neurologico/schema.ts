import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../../../shared/clinical/index";

export const capurroNeurologicInputSchema = Schema.Struct({
  skin: Schema.Literals([
    "gelatinous",
    "thin-smooth",
    "smooth-peeling",
    "thick-superficial-cracks",
    "parchment-deep-cracks",
  ]),
  ear: Schema.Literals(["flat", "partial-upper-curvature", "upper-curved", "fully-curved"]),
  breast: Schema.Literals(["not-palpable", "less-than-5-mm", "5-to-10-mm", "greater-than-10-mm"]),
  plantar: Schema.Literals([
    "absent",
    "poor-anterior-half",
    "defined-anterior-third",
    "grooves-anterior-half",
    "grooves-more-than-half",
  ]),
  scarf: Schema.Literals([
    "opposite-axillary",
    "between-opposite-and-midline",
    "midline",
    "same-axillary",
  ]),
  headDrop: Schema.Literals(["more-than-270", "180-to-270", "about-180", "less-than-180"]),
});

export const capurroNeurologicMaturityBandSchema = Schema.Literals(["preterm", "term", "postterm"]);

export const capurroNeurologicResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    score: Schema.Finite.check(Schema.isInt())
      .check(Schema.isGreaterThanOrEqualTo(0))
      .check(Schema.isLessThanOrEqualTo(109)),
    gestationalAgeDays: Schema.Finite.check(Schema.isInt()),
    completedWeeks: Schema.Finite.check(Schema.isInt()),
    remainingDays: Schema.Finite.check(Schema.isInt())
      .check(Schema.isGreaterThanOrEqualTo(0))
      .check(Schema.isLessThanOrEqualTo(6)),
    decimalWeeks: Schema.Finite,
    maturityBand: capurroNeurologicMaturityBandSchema,
  }),
);

export type CapurroNeurologicInput = typeof capurroNeurologicInputSchema.Type;
export type CapurroNeurologicResult = typeof capurroNeurologicResultSchema.Type;
