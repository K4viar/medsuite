import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../../../shared/clinical/index";

export const capurroSomaticInputSchema = Schema.Struct({
  nipple: Schema.Literals([
    "barely-visible",
    "visible-flat-small",
    "flat-large-areola",
    "raised-large-areola",
  ]),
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
});

export const capurroSomaticMaturityBandSchema = Schema.Literals(["preterm", "term", "postterm"]);

export const capurroSomaticResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    score: Schema.Finite.check(Schema.isInt())
      .check(Schema.isGreaterThanOrEqualTo(0))
      .check(Schema.isLessThanOrEqualTo(94)),
    gestationalAgeDays: Schema.Finite.check(Schema.isInt()),
    completedWeeks: Schema.Finite.check(Schema.isInt()),
    remainingDays: Schema.Finite.check(Schema.isInt())
      .check(Schema.isGreaterThanOrEqualTo(0))
      .check(Schema.isLessThanOrEqualTo(6)),
    decimalWeeks: Schema.Finite,
    maturityBand: capurroSomaticMaturityBandSchema,
  }),
);

export type CapurroSomaticInput = typeof capurroSomaticInputSchema.Type;
export type CapurroSomaticResult = typeof capurroSomaticResultSchema.Type;
