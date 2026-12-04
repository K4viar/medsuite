import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../shared/clinical/index";

import { aspectsResultSchema, type AspectsInput } from "./schema";

export function evaluateAspects(input: AspectsInput, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator("tc-precoce-aspects", input, aspectsResultSchema, options);
}
