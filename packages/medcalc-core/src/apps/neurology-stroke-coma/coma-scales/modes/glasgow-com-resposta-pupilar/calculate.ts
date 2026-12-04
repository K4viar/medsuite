import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../../../shared/clinical/index";

import { gcspResultSchema, type GcspInput } from "./schema";

export function evaluateGcsp(input: GcspInput, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator("glasgow-com-resposta-pupilar", input, gcspResultSchema, options);
}
