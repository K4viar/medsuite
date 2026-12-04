import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../../../shared/clinical/index";

import { capriniResultSchema, type CapriniInput } from "./schema";

export function evaluateCaprini(input: CapriniInput, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator("caprini-risco-de-tvp", input, capriniResultSchema, options);
}
