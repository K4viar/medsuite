import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../../../shared/clinical/index";

import { curb65ResultSchema, type Curb65Input } from "./schema";

export function evaluateCurb65(input: Curb65Input, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator("curb-65", input, curb65ResultSchema, options);
}
