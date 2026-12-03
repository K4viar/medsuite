import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../../../shared/clinical/index";

import { chads2ResultSchema, type Chads2Input } from "./schema";

export function evaluateChads2(input: Chads2Input, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator("chads2-escore", input, chads2ResultSchema, options);
}
