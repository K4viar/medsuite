import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../shared/clinical/index";

import { ccsAnginaResultSchema, type CcsAnginaInput } from "./schema";

export function evaluateCcsAngina(input: CcsAnginaInput, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator(
    "graduacao-na-angina-de-peito-ccs",
    input,
    ccsAnginaResultSchema,
    options,
  );
}
