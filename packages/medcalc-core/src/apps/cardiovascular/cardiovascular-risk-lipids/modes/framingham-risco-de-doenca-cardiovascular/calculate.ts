import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../../../shared/clinical/index";

import { framinghamResultSchema, type FraminghamInput } from "./schema";

export function evaluateFramingham(input: FraminghamInput, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator(
    "framingham-risco-de-doenca-cardiovascular",
    input,
    framinghamResultSchema,
    options,
  );
}
