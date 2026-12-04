import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../../../shared/clinical/index";

import { ppiResultSchema, type PpiInput } from "./schema";

export function evaluatePpi(input: PpiInput, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator("prognostico-paliativo-ppi", input, ppiResultSchema, options);
}
