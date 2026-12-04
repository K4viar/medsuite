import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../../../shared/clinical/index";

import { ransonResultSchema, type RansonInput } from "./schema";

export function evaluateRanson(input: RansonInput, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator("ranson-pancreatite", input, ransonResultSchema, options);
}
