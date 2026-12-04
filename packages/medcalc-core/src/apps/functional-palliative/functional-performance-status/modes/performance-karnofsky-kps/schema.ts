import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../../../shared/clinical/index";

export const kpsScoreValues = [
  "100",
  "90",
  "80",
  "70",
  "60",
  "50",
  "40",
  "30",
  "20",
  "10",
  "0",
] as const;
export const kpsScoreSchema = Schema.Literals(kpsScoreValues);

export const kpsInputSchema = Schema.Struct({
  score: kpsScoreSchema,
});

export const kpsResultSchema = simpleCalculatorResultSchema
  .pipe(
    Schema.fieldsAssign({
      value: Schema.Finite.check(Schema.isInt())
        .check(Schema.isGreaterThanOrEqualTo(0))
        .check(Schema.isLessThanOrEqualTo(100))
        .check(Schema.makeFilter((value) => (value % 10 === 0 ? undefined : "Invalid input"))),
      score: Schema.Finite.check(Schema.isInt())
        .check(Schema.isGreaterThanOrEqualTo(0))
        .check(Schema.isLessThanOrEqualTo(100))
        .check(Schema.makeFilter((score) => (score % 10 === 0 ? undefined : "Invalid input"))),
    }),
  )
  .check(
    Schema.makeFilter((result) =>
      result.value === result.score
        ? undefined
        : { path: ["value"], issue: "value deve ser igual a score" },
    ),
  );

export type KpsScore = typeof kpsScoreSchema.Type;
export type KpsInput = typeof kpsInputSchema.Type;
export type KpsResult = typeof kpsResultSchema.Type;
