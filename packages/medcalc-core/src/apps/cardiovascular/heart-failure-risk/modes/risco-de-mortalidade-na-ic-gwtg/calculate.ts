import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../../../shared/clinical/index";

import { gwtgHfResultSchema, type GwtgHfInput } from "./schema";

export function evaluateGwtgHf(input: GwtgHfInput, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator(
    "risco-de-mortalidade-na-ic-gwtg",
    input,
    gwtgHfResultSchema,
    options,
  );
}
