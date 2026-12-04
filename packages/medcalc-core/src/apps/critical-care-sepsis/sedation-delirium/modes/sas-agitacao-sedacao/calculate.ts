import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../../../shared/clinical/index";

import { sasResultSchema, type SasInput } from "./schema";

export function evaluateSas(input: SasInput, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator("sas-agitacao-sedacao", input, sasResultSchema, options);
}
