import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../../../shared/clinical/index";

import { sampsonResultSchema, type SampsonInput } from "./schema";

export function evaluateSampson(input: SampsonInput, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator("sampson-nih-ldl", input, sampsonResultSchema, options);
}
