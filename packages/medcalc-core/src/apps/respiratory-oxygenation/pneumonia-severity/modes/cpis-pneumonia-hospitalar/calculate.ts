import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../../../shared/clinical/index";

import { cpisResultSchema, type CpisInput } from "./schema";

export function evaluateCpis(input: CpisInput, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator("cpis-pneumonia-hospitalar", input, cpisResultSchema, options);
}
