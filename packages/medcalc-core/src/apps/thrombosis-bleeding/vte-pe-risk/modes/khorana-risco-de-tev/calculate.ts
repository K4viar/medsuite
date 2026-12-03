import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../../../shared/clinical/index";

import { khoranaResultSchema, type KhoranaInput } from "./schema";

export function evaluateKhorana(input: KhoranaInput, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator("khorana-risco-de-tev", input, khoranaResultSchema, options);
}
