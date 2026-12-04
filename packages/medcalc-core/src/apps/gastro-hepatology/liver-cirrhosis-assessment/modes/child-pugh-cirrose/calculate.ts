import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../../../shared/clinical/index";

import { childPughResultSchema, type ChildPughInput } from "./schema";

export function evaluateChildPugh(input: ChildPughInput, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator("child-pugh-cirrose", input, childPughResultSchema, options);
}
