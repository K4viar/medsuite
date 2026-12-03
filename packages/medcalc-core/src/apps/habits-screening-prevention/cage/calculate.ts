import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../shared/clinical/index";

import { cageResultSchema, type CageInput } from "./schema";

export function evaluateCage(input: CageInput, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator("cage", input, cageResultSchema, options);
}
