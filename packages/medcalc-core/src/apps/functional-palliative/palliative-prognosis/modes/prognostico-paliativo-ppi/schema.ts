import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../../../shared/clinical/index";

export const ppiPpsBandSchema = Schema.Literals(["10-20", "30-50", "60-100"]);
export const ppiOralIntakeSchema = Schema.Literals([
  "normal",
  "parenteral-nutrition",
  "reduced",
  "mouthfuls-or-less",
]);
export const ppiDeliriumStatusSchema = Schema.Literals([
  "absent",
  "single-medication-reversible",
  "present",
]);
export const ppiPrognosisBandSchema = Schema.Literals([
  "more-than-six-weeks",
  "less-than-six-weeks",
  "less-than-three-weeks",
]);

export const ppiInputSchema = Schema.Struct({
  ppsBand: ppiPpsBandSchema,
  oralIntake: ppiOralIntakeSchema,
  hasEdema: Schema.Boolean,
  hasDyspneaAtRest: Schema.Boolean,
  deliriumStatus: ppiDeliriumStatusSchema,
});

export const ppiResultSchema = simpleCalculatorResultSchema
  .pipe(
    Schema.fieldsAssign({
      value: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
        Schema.isLessThanOrEqualTo(15),
      ),
      score: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
        Schema.isLessThanOrEqualTo(15),
      ),
      prognosisBand: ppiPrognosisBandSchema,
    }),
  )
  .check(
    Schema.makeFilter((result) =>
      result.value === result.score
        ? undefined
        : { path: ["value"], issue: "value deve ser igual a score" },
    ),
  );

export type PpiInput = typeof ppiInputSchema.Type;
export type PpiDeliriumStatus = typeof ppiDeliriumStatusSchema.Type;
export type PpiOralIntake = typeof ppiOralIntakeSchema.Type;
export type PpiPpsBand = typeof ppiPpsBandSchema.Type;
export type PpiPrognosisBand = typeof ppiPrognosisBandSchema.Type;
export type PpiResult = typeof ppiResultSchema.Type;
