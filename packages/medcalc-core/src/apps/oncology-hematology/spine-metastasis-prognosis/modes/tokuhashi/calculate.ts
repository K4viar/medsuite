import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../../../shared/clinical/index";

import { tokuhashiResultSchema, type TokuhashiInput } from "./schema";

export function evaluateTokuhashi(input: TokuhashiInput, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator("tokuhashi", input, tokuhashiResultSchema, options);
}
