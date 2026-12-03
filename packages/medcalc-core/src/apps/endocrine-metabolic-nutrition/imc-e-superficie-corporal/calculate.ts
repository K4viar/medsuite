import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../shared/clinical/index";

import { adultBodySizeResultSchema } from "./schema";

export function evaluateAdultBodySize(input: unknown, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator(
    "imc-e-superficie-corporal",
    input,
    adultBodySizeResultSchema,
    options,
  );
}
