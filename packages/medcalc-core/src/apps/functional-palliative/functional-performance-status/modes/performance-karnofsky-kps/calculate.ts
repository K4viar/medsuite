import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../../../shared/clinical/index";

import { kpsResultSchema, type KpsInput } from "./schema";

export function evaluateKps(input: KpsInput, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator("performance-karnofsky-kps", input, kpsResultSchema, options);
}
