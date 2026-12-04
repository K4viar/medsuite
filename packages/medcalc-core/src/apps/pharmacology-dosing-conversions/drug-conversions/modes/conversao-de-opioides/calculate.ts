import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../../../shared/clinical/index";

import { opioidConversionResultSchema, type OpioidConversionInput } from "./schema";

export function evaluateOpioidConversion(
  input: OpioidConversionInput,
  options?: ClinicalEvaluateOptions,
) {
  return evaluateLeanCalculator(
    "conversao-de-opioides",
    input,
    opioidConversionResultSchema,
    options,
  );
}
