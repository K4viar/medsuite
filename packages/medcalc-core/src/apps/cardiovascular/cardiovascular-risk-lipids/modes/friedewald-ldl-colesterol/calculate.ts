import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../../../shared/clinical/index";

import { friedewaldResultSchema, type FriedewaldInput } from "./schema";

export function evaluateFriedewald(input: FriedewaldInput, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator(
    "friedewald-ldl-colesterol",
    input,
    friedewaldResultSchema,
    options,
  );
}
