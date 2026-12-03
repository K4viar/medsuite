import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../../../shared/clinical/index";

export const cpisTemperatureSchema = Schema.Literals(["normal", "mild-fever", "extreme"]);
export const cpisLeukocyteSchema = Schema.Literals(["normal", "abnormal", "abnormal-with-bands"]);
export const cpisSecretionsSchema = Schema.Literals([
  "rare",
  "abundant-nonpurulent",
  "abundant-purulent",
]);
export const cpisRadiographSchema = Schema.Literals([
  "no-infiltrate",
  "diffuse-patchy",
  "localized",
]);
export const cpisCultureSchema = Schema.Literals([
  "none-or-mild",
  "moderate-or-florid",
  "gram-consistent",
]);
export const cpisOxygenationSchema = Schema.Literals([
  "pf-over-240-or-ards",
  "pf-240-or-less-no-ards",
]);
export const cpisLikelihoodSchema = Schema.Literals(["indeterminate", "above-classic-cutoff"]);

export const cpisInputSchema = Schema.Struct({
  isAdult: Schema.Boolean,
  isMechanicallyVentilated: Schema.Boolean,
  hasSuspectedVapAfter48Hours: Schema.Boolean,
  temperature: cpisTemperatureSchema,
  leukocytes: cpisLeukocyteSchema,
  trachealSecretions: cpisSecretionsSchema,
  radiograph: cpisRadiographSchema,
  culture: cpisCultureSchema,
  oxygenation: cpisOxygenationSchema,
});

export const cpisResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    score: Schema.Finite,
    likelihood: cpisLikelihoodSchema,
  }),
);

export type CpisCulture = typeof cpisCultureSchema.Type;
export type CpisInput = typeof cpisInputSchema.Type;
export type CpisLeukocyte = typeof cpisLeukocyteSchema.Type;
export type CpisLikelihood = typeof cpisLikelihoodSchema.Type;
export type CpisOxygenation = typeof cpisOxygenationSchema.Type;
export type CpisRadiograph = typeof cpisRadiographSchema.Type;
export type CpisResult = typeof cpisResultSchema.Type;
export type CpisSecretions = typeof cpisSecretionsSchema.Type;
export type CpisTemperature = typeof cpisTemperatureSchema.Type;
