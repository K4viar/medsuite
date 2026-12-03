import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../../../shared/clinical/index";

export const lilleResponseCategorySchema = Schema.Literals(["responder", "non-responder"]);
export const lilleAssessmentDaySchema = Schema.Union([Schema.Literal(4), Schema.Literal(7)]);

export const lilleInputSchema = Schema.Struct({
  ageYears: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(18))
    .check(Schema.isLessThanOrEqualTo(100)),
  assessmentDay: lilleAssessmentDaySchema,
  albuminGDl: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(1)).check(
    Schema.isLessThanOrEqualTo(7),
  ),
  bilirubinDay0MgDl: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0.1)).check(
    Schema.isLessThanOrEqualTo(45),
  ),
  bilirubinFollowUpMgDl: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0.1)).check(
    Schema.isLessThanOrEqualTo(45),
  ),
  prothrombinTimeSeconds: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0.1)).check(
    Schema.isLessThanOrEqualTo(100),
  ),
  hasRenalInsufficiency: Schema.Boolean,
});

export const lilleResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    value: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
      Schema.isLessThanOrEqualTo(1),
    ),
    score: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
      Schema.isLessThanOrEqualTo(1),
    ),
    assessmentDay: lilleAssessmentDaySchema,
    responseCategory: lilleResponseCategorySchema,
  }),
);

export type LilleInput = typeof lilleInputSchema.Type;
export type LilleResult = typeof lilleResultSchema.Type;
export type LilleAssessmentDay = typeof lilleAssessmentDaySchema.Type;
export type LilleResponseCategory = typeof lilleResponseCategorySchema.Type;
