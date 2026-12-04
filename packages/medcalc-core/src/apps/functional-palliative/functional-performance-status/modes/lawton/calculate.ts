import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../../../shared/clinical/index";

import { lawtonResultSchema, type LawtonInput } from "./schema";

export function evaluateLawton(input: LawtonInput, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator("lawton", input, lawtonResultSchema, options);
}
