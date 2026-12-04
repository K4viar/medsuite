import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../../../shared/clinical/index";

import { fourResultSchema, type FourInput } from "./schema";

export function evaluateFour(input: FourInput, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator("coma-four", input, fourResultSchema, options);
}
