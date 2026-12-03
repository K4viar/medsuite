import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../../../shared/clinical/index";

import { newBallardResultSchema, type NewBallardInput } from "./schema";

export function evaluateNewBallard(input: NewBallardInput, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator("new-ballard-score", input, newBallardResultSchema, options);
}
