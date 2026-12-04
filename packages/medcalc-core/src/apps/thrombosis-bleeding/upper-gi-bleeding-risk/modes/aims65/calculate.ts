import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../../../shared/clinical/index";

import { aims65ResultSchema, type Aims65Input } from "./schema";

export function evaluateAims65(input: Aims65Input, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator("aims65", input, aims65ResultSchema, options);
}
