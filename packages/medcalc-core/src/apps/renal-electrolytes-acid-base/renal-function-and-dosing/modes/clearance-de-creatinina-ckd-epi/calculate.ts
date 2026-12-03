import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../../../shared/clinical/index";

import { ckdEpiResultSchema, type CkdEpiInput } from "./schema";

export function evaluateCkdEpi(input: CkdEpiInput, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator(
    "clearance-de-creatinina-ckd-epi",
    input,
    ckdEpiResultSchema,
    options,
  );
}
