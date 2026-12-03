import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../../../shared/clinical/index";

import { raimondiComaResultSchema, type RaimondiComaInput } from "./schema";

export function evaluateRaimondiComa(input: RaimondiComaInput, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator("raimondi-coma", input, raimondiComaResultSchema, options);
}
