import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../../../shared/clinical/index";

import { goldmanResultSchema, type GoldmanInput } from "./schema";

export function evaluateGoldman(input: GoldmanInput, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator("risco-cardiaco-de-goldman", input, goldmanResultSchema, options);
}
