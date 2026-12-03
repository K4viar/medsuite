import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../../../shared/clinical/index";

import { hasBledResultSchema, type HasBledInput } from "./schema";

export function evaluateHasBled(input: HasBledInput, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator("has-bled", input, hasBledResultSchema, options);
}
