import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../../../shared/clinical/index";

import { revisedGenevaResultSchema, type RevisedGenevaInput } from "./schema";

export function evaluateRevisedGeneva(
  input: RevisedGenevaInput,
  options?: ClinicalEvaluateOptions,
) {
  return evaluateLeanCalculator("revised-geneva", input, revisedGenevaResultSchema, options);
}
