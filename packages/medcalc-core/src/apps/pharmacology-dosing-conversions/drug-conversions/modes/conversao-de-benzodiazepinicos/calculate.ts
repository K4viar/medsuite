import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../../../shared/clinical/index";

import { benzodiazepineConversionResultSchema, type BenzodiazepineConversionInput } from "./schema";

export function evaluateBenzodiazepineConversion(
  input: BenzodiazepineConversionInput,
  options?: ClinicalEvaluateOptions,
) {
  return evaluateLeanCalculator(
    "conversao-de-benzodiazepinicos",
    input,
    benzodiazepineConversionResultSchema,
    options,
  );
}
