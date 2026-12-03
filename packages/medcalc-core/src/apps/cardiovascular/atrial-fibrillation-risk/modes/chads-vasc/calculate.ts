import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../../../shared/clinical/index";

import { chadsVascResultSchema, type ChadsVascInput } from "./schema";

export function evaluateChadsVasc(input: ChadsVascInput, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator("chads-vasc", input, chadsVascResultSchema, options);
}
