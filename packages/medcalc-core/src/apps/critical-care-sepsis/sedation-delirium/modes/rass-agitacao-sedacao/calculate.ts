import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../../../shared/clinical/index";

import { rassResultSchema, type RassInput } from "./schema";

export function evaluateRass(input: RassInput, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator("rass-agitacao-sedacao", input, rassResultSchema, options);
}
