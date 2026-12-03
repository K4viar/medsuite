import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../shared/clinical/index";

import { traumaImagingRulesResultSchema, type TraumaImagingRulesInput } from "./schema";

export function evaluateTraumaImagingRules(
  input: TraumaImagingRulesInput,
  options?: ClinicalEvaluateOptions,
) {
  return evaluateLeanCalculator(
    "trauma-imaging-rules",
    input,
    traumaImagingRulesResultSchema,
    options,
  );
}
