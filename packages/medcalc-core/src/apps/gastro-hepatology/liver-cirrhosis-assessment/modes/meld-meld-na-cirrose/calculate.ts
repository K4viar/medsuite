import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../../../shared/clinical/index";

import { meldResultSchema, type MeldInput } from "./schema";

export function evaluateMeld(input: MeldInput, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator("meld-meld-na-cirrose", input, meldResultSchema, options);
}
