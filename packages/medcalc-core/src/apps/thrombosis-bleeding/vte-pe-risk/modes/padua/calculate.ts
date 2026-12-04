import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../../../shared/clinical/index";

import { paduaResultSchema, type PaduaInput } from "./schema";

export function evaluatePadua(input: PaduaInput, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator("padua", input, paduaResultSchema, options);
}
