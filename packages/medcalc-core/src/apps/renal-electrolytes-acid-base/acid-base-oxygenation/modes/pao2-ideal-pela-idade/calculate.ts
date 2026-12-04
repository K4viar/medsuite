import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../../../shared/clinical/index";

import { idealPao2ResultSchema, type IdealPao2Input } from "./schema";

export function evaluateIdealPao2(input: IdealPao2Input, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator("pao2-ideal-pela-idade", input, idealPao2ResultSchema, options);
}
