import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../../../shared/clinical/index";

import { mayoResultSchema, type MayoInput } from "./schema";

export function evaluateMayo(input: MayoInput, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator("mayo-completo-para-ucu", input, mayoResultSchema, options);
}
