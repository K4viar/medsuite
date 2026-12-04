import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../../../shared/clinical/index";

import { capurroNeurologicResultSchema, type CapurroNeurologicInput } from "./schema";

export function evaluateCapurroNeurologic(
  input: CapurroNeurologicInput,
  options?: ClinicalEvaluateOptions,
) {
  return evaluateLeanCalculator(
    "ig-por-capurro-neurologico",
    input,
    capurroNeurologicResultSchema,
    options,
  );
}
