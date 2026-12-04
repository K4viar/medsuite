import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../../shared/clinical/index";

import { pecarnResultSchema, type PecarnInput } from "./schema";

export function evaluatePecarn(input: PecarnInput, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator("pecarn-head-trauma", input, pecarnResultSchema, options);
}
