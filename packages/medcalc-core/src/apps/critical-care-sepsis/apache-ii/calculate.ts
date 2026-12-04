import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../shared/clinical/index";

import { apacheResultSchema, type ApacheInput } from "./schema";

export function evaluateApache(input: ApacheInput, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator("apache-ii", input, apacheResultSchema, options);
}
