import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../shared/clinical/index";

import { ciwaArResultSchema, type CiwaArInput } from "./schema";

export function evaluateCiwaAr(input: CiwaArInput, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator("ciwa-ar", input, ciwaArResultSchema, options);
}
