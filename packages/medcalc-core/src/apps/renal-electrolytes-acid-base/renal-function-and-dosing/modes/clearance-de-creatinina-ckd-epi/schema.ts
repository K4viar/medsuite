import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../../../shared/clinical/index";

export const ckdEpiInputSchema = Schema.Struct({
  ageYears: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(18))
    .check(Schema.isLessThanOrEqualTo(120)),
  serumCreatinineMgDl: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0.1)).check(
    Schema.isLessThanOrEqualTo(20),
  ),
  sex: Schema.Literals(["female", "male"]),
  isPregnant: Schema.Boolean,
  hasUnstableCreatinine: Schema.Boolean,
});

export const ckdGfrCategorySchema = Schema.Literals(["G1", "G2", "G3a", "G3b", "G4", "G5"]);

export const ckdEpiResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    egfrMlMin173m2: Schema.Finite.check(Schema.isGreaterThan(0)),
    gfrCategory: ckdGfrCategorySchema,
  }),
);

export type CkdEpiInput = typeof ckdEpiInputSchema.Type;
export type CkdGfrCategory = typeof ckdGfrCategorySchema.Type;
export type CkdEpiResult = typeof ckdEpiResultSchema.Type;
