import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../../../shared/clinical/index";

import { upperGiBleedResultSchema, type UpperGiBleedInput } from "./schema";

export function evaluateUpperGiBleed(input: UpperGiBleedInput, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator("upper-gi-bleed", input, upperGiBleedResultSchema, options);
}
