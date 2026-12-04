import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../../../shared/clinical/index";

import { pediatricGcsResultSchema, type PediatricGcsInput } from "./schema";

export function evaluatePediatricGcs(input: PediatricGcsInput, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator("glasgow-pediatrica", input, pediatricGcsResultSchema, options);
}
