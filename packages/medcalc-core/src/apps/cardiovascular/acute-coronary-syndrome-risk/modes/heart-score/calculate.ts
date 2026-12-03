import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../../../shared/clinical/index";

import { heartScoreResultSchema, type HeartScoreInput } from "./schema";

export function evaluateHeartScore(input: HeartScoreInput, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator("heart-score", input, heartScoreResultSchema, options);
}
