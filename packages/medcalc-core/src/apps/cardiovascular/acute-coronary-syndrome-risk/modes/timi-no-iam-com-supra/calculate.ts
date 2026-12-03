import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../../../shared/clinical/index";

import { timiStemiResultSchema, type TimiStemiInput } from "./schema";

export function evaluateTimiStemi(input: TimiStemiInput, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator("timi-no-iam-com-supra", input, timiStemiResultSchema, options);
}
