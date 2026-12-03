import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../../../shared/clinical/index";

import { lilleResultSchema, type LilleInput } from "./schema";

export function evaluateLille(input: LilleInput, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator("modelo-de-risco-de-lille", input, lilleResultSchema, options);
}
