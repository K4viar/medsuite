import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../../../shared/clinical/index";

import { crusadeResultSchema, type CrusadeInput } from "./schema";

export function evaluateCrusade(input: CrusadeInput, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator("crusade-sangramento-pos-iam", input, crusadeResultSchema, options);
}
