import { Schema } from "effect";
import { CalculatorId } from "../primitives/ids";
import { NonEmptyString, UrlString } from "../schema";

export const CalculatorReference = Schema.Struct({
  citation: NonEmptyString,
  url: Schema.optional(UrlString),
});
export type CalculatorReference = Schema.Schema.Type<typeof CalculatorReference>;

export const ClinicalTrigger = Schema.Struct({
  description: NonEmptyString,
  keywords: Schema.NonEmptyArray(NonEmptyString),
});
export type ClinicalTrigger = Schema.Schema.Type<typeof ClinicalTrigger>;

export const CalculatorDescriptor = Schema.Struct({
  calculatorId: CalculatorId,
  name: NonEmptyString,
  version: NonEmptyString,
  description: NonEmptyString,
  clinicalTriggers: Schema.Array(ClinicalTrigger),
  references: Schema.Array(CalculatorReference),
});
export type CalculatorDescriptor = Schema.Schema.Type<typeof CalculatorDescriptor>;
