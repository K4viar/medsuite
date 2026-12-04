import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../../../shared/clinical/index";

import { kdigoCkdResultSchema, type KdigoCkdInput } from "./schema";

export function evaluateKdigoCkd(input: KdigoCkdInput, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator("kdigo-ckd", input, kdigoCkdResultSchema, options);
}
