import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../../../shared/clinical/index";

import { appendicitisRiskResultSchema, type AppendicitisRiskInput } from "./schema";

export function evaluateAppendicitisRisk(
  input: AppendicitisRiskInput,
  options?: ClinicalEvaluateOptions,
) {
  return evaluateLeanCalculator("appendicitis-risk", input, appendicitisRiskResultSchema, options);
}
