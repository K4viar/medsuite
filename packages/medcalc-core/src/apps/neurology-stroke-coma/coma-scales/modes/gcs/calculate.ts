import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../../../shared/clinical/index";

import { gcsResultSchema, type GcsInput } from "./schema";

export function evaluateGcs(input: GcsInput, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator("gcs", input, gcsResultSchema, options);
}
