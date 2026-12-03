import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../../../shared/clinical/index";

import { tomitaResultSchema, type TomitaInput } from "./schema";

export function evaluateTomita(input: TomitaInput, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator("tomita", input, tomitaResultSchema, options);
}
