import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../../../shared/clinical/index";

import { scoradResultSchema, type ScoradInput } from "./schema";

export function evaluateScorad(input: ScoradInput, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator(
    "gravidade-da-dermatite-atopica-scorad",
    input,
    scoradResultSchema,
    options,
  );
}
