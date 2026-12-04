import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../../../shared/clinical/index";

export const corticosteroidIdSchema = Schema.Literals([
  "hydrocortisone",
  "prednisone",
  "prednisolone",
  "methylprednisolone",
  "dexamethasone",
  "betamethasone",
]);

export const corticosteroidConversionInputSchema = Schema.Struct({
  fromSteroid: corticosteroidIdSchema,
  toSteroid: corticosteroidIdSchema,
  doseMg: Schema.Finite.check(Schema.isGreaterThan(0)).check(Schema.isLessThanOrEqualTo(10000)),
});

export const corticosteroidConversionResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    prednisoneEquivalentMg: Schema.Finite.check(Schema.isGreaterThan(0)),
    convertedDoseMg: Schema.Finite.check(Schema.isGreaterThan(0)),
  }),
);

export type CorticosteroidId = typeof corticosteroidIdSchema.Type;
export type CorticosteroidConversionInput = typeof corticosteroidConversionInputSchema.Type;
export type CorticosteroidConversionResult = typeof corticosteroidConversionResultSchema.Type;
