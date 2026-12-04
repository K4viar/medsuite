import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../../../shared/clinical/index";

import { kdigoAkiResultSchema, type KdigoAkiInput } from "./schema";

export function evaluateKdigoAki(input: KdigoAkiInput, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator("kdigo-aki", input, kdigoAkiResultSchema, options);
}
