import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../shared/clinical/index";

import { apgarResultSchema, type ApgarScoreInput } from "./schema";

export function evaluateApgarScore(input: ApgarScoreInput, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator("apgar-score", input, apgarResultSchema, options);
}
