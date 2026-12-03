import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../../../shared/clinical/index";

import { katzAdlResultSchema, type KatzAdlInput } from "./schema";

export function evaluateKatzAdl(input: KatzAdlInput, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator("katz-adl", input, katzAdlResultSchema, options);
}
