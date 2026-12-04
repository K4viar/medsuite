import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../shared/clinical/index";

import { lightCriteriaResultSchema, type LightCriteriaInput } from "./schema";

export function evaluateLightCriteria(
  input: LightCriteriaInput,
  options?: ClinicalEvaluateOptions,
) {
  return evaluateLeanCalculator("light-criteria", input, lightCriteriaResultSchema, options);
}
