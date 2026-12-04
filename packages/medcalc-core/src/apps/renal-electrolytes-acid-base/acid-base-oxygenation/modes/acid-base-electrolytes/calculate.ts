import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../../../shared/clinical/index";

import { acidBaseElectrolytesResultSchema } from "./schema";

export function evaluateAcidBaseElectrolytes(input: unknown, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator(
    "acid-base-electrolytes",
    input ?? null,
    acidBaseElectrolytesResultSchema,
    options,
  );
}
