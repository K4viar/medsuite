import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../../../shared/clinical/index";

import { infusionConversionResultSchema, type InfusionConversionInput } from "./schema";

export function evaluateInfusionConversion(
  input: InfusionConversionInput,
  options?: ClinicalEvaluateOptions,
) {
  return evaluateLeanCalculator(
    "conversao-entre-mcg-kg-min-e-ml-h",
    input,
    infusionConversionResultSchema,
    options,
  );
}
