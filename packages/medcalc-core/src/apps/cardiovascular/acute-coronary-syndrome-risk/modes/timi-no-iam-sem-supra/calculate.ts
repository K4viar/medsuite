import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../../../shared/clinical/index";

import { timiNsteResultSchema, type TimiNsteInput } from "./schema";

export function evaluateTimiNste(input: TimiNsteInput, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator("timi-no-iam-sem-supra", input, timiNsteResultSchema, options);
}
