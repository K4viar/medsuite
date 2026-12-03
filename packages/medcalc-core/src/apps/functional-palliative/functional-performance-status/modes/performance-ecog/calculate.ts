import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../../../shared/clinical/index";

import { ecogResultSchema, type EcogInput } from "./schema";

export function evaluateEcog(input: EcogInput, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator("performance-ecog", input, ecogResultSchema, options);
}
