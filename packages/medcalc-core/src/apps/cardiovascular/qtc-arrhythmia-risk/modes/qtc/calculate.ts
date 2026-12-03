import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../../../shared/clinical/index";

import { qtcResultSchema, type QtcInput } from "./schema";

export function evaluateQtc(input: QtcInput, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator("qtc", input, qtcResultSchema, options);
}
