import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../shared/clinical/index";

export const ccsClassSchema = Schema.Literals(["I", "II", "III", "IV"]);

export const ccsAnginaInputSchema = Schema.Struct({
  anginaClass: ccsClassSchema,
});

export const ccsAnginaResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    anginaClass: ccsClassSchema,
    classNumber: Schema.Finite,
  }),
);

export type CcsClass = typeof ccsClassSchema.Type;
export type CcsAnginaInput = typeof ccsAnginaInputSchema.Type;
export type CcsAnginaResult = typeof ccsAnginaResultSchema.Type;
