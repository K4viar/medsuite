import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../shared/clinical/index";

import { soreThroatResultSchema, type SoreThroatInput } from "./schema";

export function evaluateSoreThroat(input: SoreThroatInput, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator("sore-throat", input, soreThroatResultSchema, options);
}
