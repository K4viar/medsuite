import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../shared/clinical/index";

import { rIssResultSchema, type RIssInput } from "./schema";

export function evaluateRIss(input: RIssInput, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator(
    "prognostico-no-mieloma-multiplo-r-iss",
    input,
    rIssResultSchema,
    options,
  );
}
