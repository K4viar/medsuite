import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../shared/clinical/index";

import { nihssResultSchema, type NihssAssessmentInput } from "./schema";

export function evaluateNihss(input: NihssAssessmentInput, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator("nihss", input, nihssResultSchema, options);
}
