import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../../../shared/clinical/index";

import { leeResultSchema, type LeeInput } from "./schema";

export function evaluateLee(input: LeeInput, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator("lee", input, leeResultSchema, options);
}
