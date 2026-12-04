import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../shared/clinical/index";

import { bishopResultSchema, type BishopScoreInput } from "./schema";

export function evaluateBishopScore(input: BishopScoreInput, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator("bishop-score", input, bishopResultSchema, options);
}
