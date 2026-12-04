import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../../../shared/clinical/index";

import { pediatricFluidsResultSchema, type PediatricFluidsInput } from "./schema";

export function evaluatePediatricFluids(
  input: PediatricFluidsInput,
  options?: ClinicalEvaluateOptions,
) {
  return evaluateLeanCalculator("pediatric-fluids", input, pediatricFluidsResultSchema, options);
}
