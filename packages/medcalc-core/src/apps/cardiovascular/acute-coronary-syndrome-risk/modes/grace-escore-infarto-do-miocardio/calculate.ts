import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../../../shared/clinical/index";

import { graceResultSchema, type GraceInput } from "./schema";

export function evaluateGrace(input: GraceInput, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator(
    "grace-escore-infarto-do-miocardio",
    input,
    graceResultSchema,
    options,
  );
}
