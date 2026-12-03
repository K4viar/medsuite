import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../../../shared/clinical/index";

import { fib4ResultSchema, type Fib4Input } from "./schema";

export function evaluateFib4(input: Fib4Input, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator("fib-4", input, fib4ResultSchema, options);
}
