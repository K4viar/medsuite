import { Schema } from "effect";

const nonNegativeUnit = Schema.Literals([
  "mg",
  "mcg",
  "g",
  "mL",
  "UI",
  "mg/kg",
  "mg/dL",
  "mL/min/1.73m2",
  "mmHg",
  "bpm",
  "rpm",
  "kg",
  "cm",
]);
export const ClinicalUnit = Schema.Literals([...nonNegativeUnit.literals, "%", "°C"]);
export type ClinicalUnit = Schema.Schema.Type<typeof ClinicalUnit>;

export const NonNegativeNumber = Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0));
export const Percent = Schema.Finite.check(Schema.isBetween({ minimum: 0, maximum: 100 }));
export const Fraction = Schema.Finite.check(Schema.isBetween({ minimum: 0, maximum: 1 }));
export const ClinicalMeasurement = Schema.Union([
  Schema.Struct({ value: Percent, unit: Schema.Literal("%") }),
  Schema.Struct({ value: Schema.Finite, unit: Schema.Literal("°C") }),
  Schema.Struct({ value: NonNegativeNumber, unit: nonNegativeUnit }),
]);
export type ClinicalMeasurement = Schema.Schema.Type<typeof ClinicalMeasurement>;
