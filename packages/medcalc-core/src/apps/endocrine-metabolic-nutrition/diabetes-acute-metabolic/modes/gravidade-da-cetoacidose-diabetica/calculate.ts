import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../../../shared/clinical/index";

import { dkaSeverityResultSchema, type DkaSeverityInput } from "./schema";

export function evaluateDkaSeverity(input: DkaSeverityInput, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator(
    "gravidade-da-cetoacidose-diabetica",
    input,
    dkaSeverityResultSchema,
    options,
  );
}
