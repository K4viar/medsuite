import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../shared/clinical/index";

export const timeToFirstCigaretteSchema = Schema.Literals([
  "within5",
  "sixToThirty",
  "thirtyOneToSixty",
  "afterSixty",
]);
export const cigarettesPerDaySchema = Schema.Literals([
  "tenOrLess",
  "elevenToTwenty",
  "twentyOneToThirty",
  "thirtyOneOrMore",
]);
export const yesNoSchema = Schema.Literals(["yes", "no"]);
export const hardestToGiveUpSchema = Schema.Literals(["firstMorning", "other"]);

export const fagerstromInputSchema = Schema.Struct({
  timeToFirstCigarette: timeToFirstCigaretteSchema,
  hardToRefrain: yesNoSchema,
  hardestToGiveUp: hardestToGiveUpSchema,
  cigarettesPerDay: cigarettesPerDaySchema,
  smokesMoreMorning: yesNoSchema,
  smokesWhenIll: yesNoSchema,
});

export const fagerstromResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    score: Schema.Finite.check(Schema.isInt())
      .check(Schema.isGreaterThanOrEqualTo(0))
      .check(Schema.isLessThanOrEqualTo(10)),
    dependenceLevel: Schema.Literals(["muito baixa", "baixa", "média", "elevada", "muito elevada"]),
  }),
);

export type FagerstromInput = typeof fagerstromInputSchema.Type;
export type FagerstromResult = typeof fagerstromResultSchema.Type;
