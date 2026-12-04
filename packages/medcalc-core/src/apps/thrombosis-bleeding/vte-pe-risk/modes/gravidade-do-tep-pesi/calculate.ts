import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../../../shared/clinical/index";

import { pesiResultSchema, type PesiInput } from "./schema";

export function evaluatePesi(input: PesiInput, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator("gravidade-do-tep-pesi", input, pesiResultSchema, options);
}
