import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../shared/clinical/index";

import { aldreteResultSchema, type AldreteInput } from "./schema";

export function evaluateAldrete(input: AldreteInput, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator("aldrete-e-kroulik", input, aldreteResultSchema, options);
}
