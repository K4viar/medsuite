import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../../../shared/clinical/index";

export const lawtonTelephoneLevelSchema = Schema.Literals([
  "initiates-and-dials",
  "dials-familiar-numbers",
  "answers-only",
  "does-not-use",
]);
export const lawtonShoppingLevelSchema = Schema.Literals([
  "all-shopping-independent",
  "small-purchases-independent",
  "needs-companion",
  "unable-to-shop",
]);
export const lawtonFoodPreparationLevelSchema = Schema.Literals([
  "plans-prepares-serves",
  "ingredients-provided",
  "heats-or-inadequate-diet",
  "meals-prepared-and-served",
]);
export const lawtonHousekeepingLevelSchema = Schema.Literals([
  "independent-or-heavy-help",
  "light-daily-tasks",
  "light-tasks-inadequate-cleanliness",
  "needs-help-all-tasks",
  "no-housekeeping",
]);
export const lawtonLaundryLevelSchema = Schema.Literals([
  "all-personal-laundry",
  "small-items-only",
  "all-laundry-by-others",
]);
export const lawtonTransportationLevelSchema = Schema.Literals([
  "public-independent-or-drives",
  "self-arranged-taxi",
  "public-with-companion",
  "assisted-car-or-taxi",
  "does-not-travel",
]);
export const lawtonMedicationLevelSchema = Schema.Literals([
  "correct-dose-and-time",
  "prearranged-doses",
  "unable-to-dispense",
]);
export const lawtonFinancesLevelSchema = Schema.Literals([
  "independent",
  "daily-purchases-with-help",
  "unable-to-handle-money",
]);

export const lawtonInputSchema = Schema.Struct({
  telephoneUse: lawtonTelephoneLevelSchema,
  shopping: lawtonShoppingLevelSchema,
  foodPreparation: lawtonFoodPreparationLevelSchema,
  housekeeping: lawtonHousekeepingLevelSchema,
  laundry: lawtonLaundryLevelSchema,
  transportation: lawtonTransportationLevelSchema,
  medicationManagement: lawtonMedicationLevelSchema,
  financialManagement: lawtonFinancesLevelSchema,
});

export const lawtonResultSchema = simpleCalculatorResultSchema
  .pipe(
    Schema.fieldsAssign({
      value: Schema.Finite.check(Schema.isInt())
        .check(Schema.isGreaterThanOrEqualTo(0))
        .check(Schema.isLessThanOrEqualTo(8)),
      score: Schema.Finite.check(Schema.isInt())
        .check(Schema.isGreaterThanOrEqualTo(0))
        .check(Schema.isLessThanOrEqualTo(8)),
      maxScore: Schema.Literal(8),
    }),
  )
  .check(
    Schema.makeFilter((result) =>
      result.value === result.score
        ? undefined
        : { path: ["value"], issue: "value deve ser igual a score" },
    ),
  );

export type LawtonInput = typeof lawtonInputSchema.Type;
export type LawtonTelephoneLevel = typeof lawtonTelephoneLevelSchema.Type;
export type LawtonShoppingLevel = typeof lawtonShoppingLevelSchema.Type;
export type LawtonFoodPreparationLevel = typeof lawtonFoodPreparationLevelSchema.Type;
export type LawtonHousekeepingLevel = typeof lawtonHousekeepingLevelSchema.Type;
export type LawtonLaundryLevel = typeof lawtonLaundryLevelSchema.Type;
export type LawtonTransportationLevel = typeof lawtonTransportationLevelSchema.Type;
export type LawtonMedicationLevel = typeof lawtonMedicationLevelSchema.Type;
export type LawtonFinancesLevel = typeof lawtonFinancesLevelSchema.Type;
export type LawtonResult = typeof lawtonResultSchema.Type;
