import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../shared/clinical/index";

import { sicResultSchema, type SicInput } from "./schema";

export function evaluateSic(input: SicInput, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator("sic-sepsis-induced-coagulopathy", input, sicResultSchema, options);
}
