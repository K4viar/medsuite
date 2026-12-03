import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../../../shared/clinical/index";

export const rassScoreSchema = Schema.Literals([
  "4",
  "3",
  "2",
  "1",
  "0",
  "-1",
  "-2",
  "-3",
  "-4",
  "-5",
]);

export const rassInputSchema = Schema.Struct({
  score: rassScoreSchema,
});

export const rassResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    score: Schema.Finite,
  }),
);

export type RassScore = typeof rassScoreSchema.Type;
export type RassInput = typeof rassInputSchema.Type;
export type RassResult = typeof rassResultSchema.Type;
