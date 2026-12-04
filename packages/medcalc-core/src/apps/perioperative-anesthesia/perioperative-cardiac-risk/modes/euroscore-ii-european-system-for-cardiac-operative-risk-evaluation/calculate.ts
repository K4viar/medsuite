import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../../../shared/clinical/index";

import { euroscoreIiResultSchema, type EuroscoreIiInput } from "./schema";

export function evaluateEuroscoreIi(input: EuroscoreIiInput, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator(
    "euroscore-ii-european-system-for-cardiac-operative-risk-evaluation",
    input,
    euroscoreIiResultSchema,
    options,
  );
}
