import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../../../shared/clinical/index";

import { barthelIndexResultSchema, type BarthelIndexInput } from "./schema";

export function evaluateBarthelIndex(input: BarthelIndexInput, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator("barthel-index", input, barthelIndexResultSchema, options);
}
