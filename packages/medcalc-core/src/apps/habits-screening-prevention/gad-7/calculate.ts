import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../shared/clinical/index";

import { gad7ResultSchema, type Gad7Input } from "./schema";

export function evaluateGad7(input: Gad7Input, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator("gad-7", input, gad7ResultSchema, options);
}
