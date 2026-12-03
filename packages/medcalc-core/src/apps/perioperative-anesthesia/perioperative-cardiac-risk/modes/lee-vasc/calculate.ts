import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../../../shared/clinical/index";

import { leeVascResultSchema, type LeeVascInput } from "./schema";

export function evaluateLeeVasc(input: LeeVascInput, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator("lee-vasc", input, leeVascResultSchema, options);
}
