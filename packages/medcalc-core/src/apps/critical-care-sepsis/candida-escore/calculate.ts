import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../shared/clinical/index";

import { candidaScoreResultSchema, type CandidaScoreInput } from "./schema";

export function evaluateCandidaScore(input: CandidaScoreInput, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator("candida-escore", input, candidaScoreResultSchema, options);
}
