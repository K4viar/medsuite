import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../shared/clinical/index";

export const ADULT_BODY_SIZE_MIN_AGE_YEARS = 20;
export const ADULT_BODY_SIZE_OLDER_AGE_YEARS = 60;
export const ADULT_BODY_SIZE_MAX_AGE_YEARS = 130;
export const ADULT_BODY_SIZE_MIN_HEIGHT_CM = 50;
export const ADULT_BODY_SIZE_MAX_HEIGHT_CM = 260;
export const ADULT_BODY_SIZE_MIN_WEIGHT_KG = 2;
export const ADULT_BODY_SIZE_MAX_WEIGHT_KG = 500;

export const adultBodySizeInputSchema = Schema.Struct({
  ageYears: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(ADULT_BODY_SIZE_MIN_AGE_YEARS))
    .check(Schema.isLessThanOrEqualTo(ADULT_BODY_SIZE_MAX_AGE_YEARS)),
  heightCm: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(ADULT_BODY_SIZE_MIN_HEIGHT_CM)).check(
    Schema.isLessThanOrEqualTo(ADULT_BODY_SIZE_MAX_HEIGHT_CM),
  ),
  weightKg: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(ADULT_BODY_SIZE_MIN_WEIGHT_KG)).check(
    Schema.isLessThanOrEqualTo(ADULT_BODY_SIZE_MAX_WEIGHT_KG),
  ),
});

export type AdultBodySizeInput = typeof adultBodySizeInputSchema.Type;

export const adultBmiCategorySchema = Schema.Literals([
  "underweight",
  "normal",
  "overweight",
  "obesity",
]);
export const adultBmiReferenceSchema = Schema.Literals(["who-adult", "sisvan-older-adult"]);

export const adultBodySizeResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    bmi: Schema.Finite.check(Schema.isGreaterThan(0)),
    bmiCategory: adultBmiCategorySchema,
    bmiReference: adultBmiReferenceSchema,
    bsaMostellerM2: Schema.Finite.check(Schema.isGreaterThan(0)),
    bsaDuBoisM2: Schema.Finite.check(Schema.isGreaterThan(0)),
  }),
);

export type AdultBmiCategory = typeof adultBmiCategorySchema.Type;
export type AdultBmiReference = typeof adultBmiReferenceSchema.Type;
export type AdultBodySizeResult = typeof adultBodySizeResultSchema.Type;
