import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../shared/clinical/index";

import { phq9ResultSchema, type Phq9Input } from "./schema";

export function evaluatePhq9(input: Phq9Input, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator("phq-9", input, phq9ResultSchema, options);
}
