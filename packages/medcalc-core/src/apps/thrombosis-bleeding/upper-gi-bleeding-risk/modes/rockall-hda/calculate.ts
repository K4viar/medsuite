import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../../../shared/clinical/index";

import { rockallResultSchema, type RockallInput } from "./schema";

export function evaluateRockall(input: RockallInput, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator("rockall-hda", input, rockallResultSchema, options);
}
