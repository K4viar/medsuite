import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../shared/clinical/index";

import { goldAbeResultSchema, type GoldAbeInput } from "./schema";

export function evaluateGoldAbe(input: GoldAbeInput, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator("gold-abe", input, goldAbeResultSchema, options);
}
