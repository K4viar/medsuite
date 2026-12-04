import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../shared/clinical/index";

import { abcd2ResultSchema, type Abcd2Input } from "./schema";

export function evaluateAbcd2(input: Abcd2Input, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator("abcd2-ait", input, abcd2ResultSchema, options);
}
