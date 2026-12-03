import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../../../shared/clinical/index";

import { simplifiedPesiResultSchema, type SimplifiedPesiInput } from "./schema";

export function evaluateSimplifiedPesi(
  input: SimplifiedPesiInput,
  options?: ClinicalEvaluateOptions,
) {
  return evaluateLeanCalculator(
    "pesi-simplificado-gravidade-do-tep",
    input,
    simplifiedPesiResultSchema,
    options,
  );
}
