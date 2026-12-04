import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../../../shared/clinical/index";

export const abgInterpreterInputSchema = Schema.Struct({
  isAdult: Schema.Boolean,
  isPregnant: Schema.Boolean,
  ph: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(6.8)).check(
    Schema.isLessThanOrEqualTo(7.8),
  ),
  paco2MmHg: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(10)).check(
    Schema.isLessThanOrEqualTo(120),
  ),
  bicarbonateMeqL: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(2)).check(
    Schema.isLessThanOrEqualTo(60),
  ),
  sodiumMeqL: Schema.optional(
    Schema.Finite.check(Schema.isGreaterThanOrEqualTo(100)).check(Schema.isLessThanOrEqualTo(180)),
  ),
  chlorideMeqL: Schema.optional(
    Schema.Finite.check(Schema.isGreaterThanOrEqualTo(60)).check(Schema.isLessThanOrEqualTo(140)),
  ),
  albuminGdl: Schema.optional(
    Schema.Finite.check(Schema.isGreaterThanOrEqualTo(1)).check(Schema.isLessThanOrEqualTo(6)),
  ),
}).check(
  Schema.makeFilter((input) => {
    const issues: Schema.FilterIssue[] = [];
    const hasSodium = input.sodiumMeqL !== undefined;
    const hasChloride = input.chlorideMeqL !== undefined;
    if (hasSodium !== hasChloride) {
      issues.push({
        path: [hasSodium ? "chlorideMeqL" : "sodiumMeqL"],
        issue: "Para calcular o ânion gap, informe sódio e cloro juntos.",
      });
    }

    if (input.albuminGdl !== undefined && (!hasSodium || !hasChloride)) {
      issues.push({
        path: ["albuminGdl"],
        issue: "A correção por albumina exige sódio e cloro para calcular primeiro o ânion gap.",
      });
    }

    return issues;
  }),
);

export const phStatusSchema = Schema.Literals(["acidemia", "normal", "alkalemia"]);

export const abgInterpreterResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    phStatus: phStatusSchema,
    primaryPattern: Schema.String,
    expectedCompensation: Schema.String,
    anionGap: Schema.optional(Schema.Finite),
    correctedAnionGap: Schema.optional(Schema.Finite),
  }),
);

export type AbgInterpreterInput = typeof abgInterpreterInputSchema.Type;
export type PhStatus = typeof phStatusSchema.Type;
export type AbgInterpreterResult = typeof abgInterpreterResultSchema.Type;
