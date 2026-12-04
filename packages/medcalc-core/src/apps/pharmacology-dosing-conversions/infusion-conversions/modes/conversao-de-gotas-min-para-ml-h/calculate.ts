import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../../../shared/clinical/index";

import { dropsConversionResultSchema, type DropsConversionInput } from "./schema";

export function evaluateDropsConversion(
  input: DropsConversionInput,
  options?: ClinicalEvaluateOptions,
) {
  return evaluateLeanCalculator(
    "conversao-de-gotas-min-para-ml-h",
    input,
    dropsConversionResultSchema,
    options,
  );
}
