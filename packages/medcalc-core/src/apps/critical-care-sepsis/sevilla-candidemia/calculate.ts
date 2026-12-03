import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../shared/clinical/index";

import { sevilleResultSchema, type SevilleInput } from "./schema";

export function evaluateSeville(input: SevilleInput, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator("sevilla-candidemia", input, sevilleResultSchema, options);
}
