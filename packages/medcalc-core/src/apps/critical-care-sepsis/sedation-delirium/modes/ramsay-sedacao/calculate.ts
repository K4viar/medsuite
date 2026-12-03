import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../../../shared/clinical/index";

import { ramsayResultSchema, type RamsayInput } from "./schema";

export function evaluateRamsay(input: RamsayInput, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator("ramsay-sedacao", input, ramsayResultSchema, options);
}
