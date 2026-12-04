import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../shared/clinical/index";

import { roxResultSchema, type RoxInput } from "./schema";

export function evaluateRox(input: RoxInput, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator("rox-index", input, roxResultSchema, options);
}
