import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../../../shared/clinical/index";

export const ramsayScoreSchema = Schema.Literals(["1", "2", "3", "4", "5", "6"]);

export const ramsayInputSchema = Schema.Struct({
  score: ramsayScoreSchema,
});

export const ramsayResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    score: Schema.Finite,
  }),
);

export type RamsayScore = typeof ramsayScoreSchema.Type;
export type RamsayInput = typeof ramsayInputSchema.Type;
export type RamsayResult = typeof ramsayResultSchema.Type;
