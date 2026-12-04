import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../shared/clinical/index";

import { sapsIiResultSchema, type SapsIiInput } from "./schema";

export function evaluateSapsIi(input: SapsIiInput, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator("saps-ii-gravidade-em-cti", input, sapsIiResultSchema, options);
}
