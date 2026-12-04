import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../../../shared/clinical/index";

import { papResultSchema, type PapInput } from "./schema";

export function evaluatePap(input: PapInput, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator("prognostico-paliativo-pap", input, papResultSchema, options);
}
