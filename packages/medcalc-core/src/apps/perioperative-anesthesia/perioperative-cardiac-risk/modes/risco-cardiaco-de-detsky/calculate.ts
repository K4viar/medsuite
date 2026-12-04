import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../../../shared/clinical/index";

import { detskyResultSchema, type DetskyInput } from "./schema";

export function evaluateDetsky(input: DetskyInput, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator("risco-cardiaco-de-detsky", input, detskyResultSchema, options);
}
