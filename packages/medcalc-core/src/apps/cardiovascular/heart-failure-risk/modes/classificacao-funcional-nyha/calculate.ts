import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../../../shared/clinical/index";

import { nyhaResultSchema, type NyhaInput } from "./schema";

export function evaluateNyha(input: NyhaInput, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator("classificacao-funcional-nyha", input, nyhaResultSchema, options);
}
