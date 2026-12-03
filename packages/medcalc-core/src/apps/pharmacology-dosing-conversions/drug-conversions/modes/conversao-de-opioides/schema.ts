import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../../../shared/clinical/index";

export const opioidIdSchema = Schema.Literals([
  "codeine",
  "fentanylTransdermal",
  "hydrocodone",
  "hydromorphone",
  "methadone",
  "morphine",
  "oxycodone",
  "oxymorphone",
  "tapentadol",
  "tramadol",
]);

export const opioidConversionInputSchema = Schema.Struct({
  fromOpioid: opioidIdSchema,
  dailyDose: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0.01)).check(
    Schema.isLessThanOrEqualTo(100000),
  ),
});

export const opioidConversionResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    mmePerDay: Schema.Finite.check(Schema.isGreaterThan(0)),
  }),
);

export type OpioidId = typeof opioidIdSchema.Type;
export type OpioidConversionInput = typeof opioidConversionInputSchema.Type;
export type OpioidConversionResult = typeof opioidConversionResultSchema.Type;
