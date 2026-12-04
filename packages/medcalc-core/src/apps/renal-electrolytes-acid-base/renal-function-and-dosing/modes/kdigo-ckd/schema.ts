import { Schema, Struct } from "effect";
import { strictStruct } from "../../../../../shared/schema";

import { simpleCalculatorResultSchema } from "../../../../../shared/clinical/index";

import { ckdEpiInputSchema, ckdGfrCategorySchema } from "../clearance-de-creatinina-ckd-epi/schema";

const shared = {
  acrMgG: Schema.optional(Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0))),
  persistentAtLeastThreeMonths: Schema.optional(Schema.Boolean),
  otherKidneyDamage: Schema.optional(Schema.Boolean),
  cause: Schema.optional(
    Schema.Trim.check(Schema.isMinCodePoints(1)).pipe(Schema.annotateEncoded({ minLength: 1 })),
  ),
};

export const enteredInputSchema = Schema.Struct({
  ...shared,
  indexedEgfr: Schema.optional(Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0))),
  ageYears: Schema.optional(
    Schema.Finite.check(Schema.isInt())
      .check(Schema.isGreaterThanOrEqualTo(0))
      .check(Schema.isLessThanOrEqualTo(130)),
  ),
});

export const estimatedDraftSchema = ckdEpiInputSchema
  .mapFields(Struct.map(Schema.optional))
  .pipe(Schema.fieldsAssign(shared));
export const estimatedInputSchema = Schema.Struct({
  ...shared,
  ckdEpi: Schema.optional(ckdEpiInputSchema),
});
export const kdigoCkdInputSchema = Schema.Union([
  strictStruct(estimatedInputSchema),
  strictStruct(enteredInputSchema),
]);

export type KdigoCkdInput = typeof kdigoCkdInputSchema.Type;

export const kdigoCkdResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    gfrCategory: Schema.NullOr(ckdGfrCategorySchema),
    albuminuriaCategory: Schema.NullOr(Schema.Literals(["A1", "A2", "A3"])),
    risk: Schema.NullOr(Schema.Literals(["low", "moderate", "high", "very-high"])),
    ckdStatus: Schema.Literals([
      "criteria-met",
      "criteria-absent",
      "criteria-incomplete",
      "chronicity-unconfirmed",
      "age-specific-reference",
    ]),
  }),
);
