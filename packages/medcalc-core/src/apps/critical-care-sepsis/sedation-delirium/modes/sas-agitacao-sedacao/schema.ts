import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../../../shared/clinical/index";

export const sasScoreSchema = Schema.Literals(["1", "2", "3", "4", "5", "6", "7"]);

export const sasInputSchema = Schema.Struct({
  score: sasScoreSchema,
});

export const sasResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    score: Schema.Finite,
  }),
);

export type SasScore = typeof sasScoreSchema.Type;
export type SasInput = typeof sasInputSchema.Type;
export type SasResult = typeof sasResultSchema.Type;
