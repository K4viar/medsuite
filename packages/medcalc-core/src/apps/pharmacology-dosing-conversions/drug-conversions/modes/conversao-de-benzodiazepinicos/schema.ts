import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../../../shared/clinical/index";

export const benzodiazepineIdSchema = Schema.Literals([
  "diazepam",
  "alprazolam",
  "chlordiazepoxide",
  "clobazam",
  "clonazepam",
  "lorazepam",
  "nitrazepam",
  "oxazepam",
  "temazepam",
]);

export const benzodiazepineConversionInputSchema = Schema.Struct({
  fromBenzodiazepine: benzodiazepineIdSchema,
  toBenzodiazepine: benzodiazepineIdSchema,
  doseMg: Schema.Finite.check(Schema.isGreaterThan(0)).check(Schema.isLessThanOrEqualTo(10000)),
});

export const benzodiazepineConversionResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    diazepamEquivalentMg: Schema.Finite.check(Schema.isGreaterThan(0)),
    convertedDoseMg: Schema.Finite.check(Schema.isGreaterThan(0)),
  }),
);

export type BenzodiazepineId = typeof benzodiazepineIdSchema.Type;
export type BenzodiazepineConversionInput = typeof benzodiazepineConversionInputSchema.Type;
export type BenzodiazepineConversionResult = typeof benzodiazepineConversionResultSchema.Type;
