import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../../../shared/clinical/index";

import { corticosteroidConversionResultSchema, type CorticosteroidConversionInput } from "./schema";

export function evaluateCorticosteroidConversion(
  input: CorticosteroidConversionInput,
  options?: ClinicalEvaluateOptions,
) {
  return evaluateLeanCalculator(
    "conversao-de-corticoides",
    input,
    corticosteroidConversionResultSchema,
    options,
  );
}
