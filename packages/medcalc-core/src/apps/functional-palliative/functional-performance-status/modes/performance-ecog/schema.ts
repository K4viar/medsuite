import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../../../shared/clinical/index";

export const ecogScoreSchema = Schema.Literals(["0", "1", "2", "3", "4", "5"]);

export const ecogInputSchema = Schema.Struct({
  score: ecogScoreSchema,
});

export const ecogResultSchema = simpleCalculatorResultSchema
  .pipe(
    Schema.fieldsAssign({
      value: Schema.Finite.check(Schema.isInt())
        .check(Schema.isGreaterThanOrEqualTo(0))
        .check(Schema.isLessThanOrEqualTo(5)),
      score: Schema.Finite.check(Schema.isInt())
        .check(Schema.isGreaterThanOrEqualTo(0))
        .check(Schema.isLessThanOrEqualTo(5)),
    }),
  )
  .check(
    Schema.makeFilter((result) =>
      result.value === result.score
        ? undefined
        : { path: ["value"], issue: "value deve ser igual a score" },
    ),
  );

export type EcogScore = typeof ecogScoreSchema.Type;
export type EcogInput = typeof ecogInputSchema.Type;
export type EcogResult = typeof ecogResultSchema.Type;
