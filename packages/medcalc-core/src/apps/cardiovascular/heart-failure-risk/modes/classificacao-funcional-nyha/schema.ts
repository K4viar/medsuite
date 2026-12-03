import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../../../shared/clinical/index";

export const nyhaClassSchema = Schema.Literals(["I", "II", "III", "IV"]);

export const nyhaInputSchema = Schema.Struct({
  functionalClass: nyhaClassSchema,
});

export const nyhaResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    functionalClass: nyhaClassSchema,
    classNumber: Schema.Finite,
  }),
);

export type NyhaClass = typeof nyhaClassSchema.Type;
export type NyhaInput = typeof nyhaInputSchema.Type;
export type NyhaResult = typeof nyhaResultSchema.Type;
