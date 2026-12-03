import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../../../shared/clinical/index";

import { bicarbonateReplacementResultSchema, type BicarbonateReplacementInput } from "./schema";

export function evaluateBicarbonateReplacement(
  input: BicarbonateReplacementInput,
  options?: ClinicalEvaluateOptions,
) {
  return evaluateLeanCalculator(
    "reposicao-de-bicarbonato",
    input,
    bicarbonateReplacementResultSchema,
    options,
  );
}
