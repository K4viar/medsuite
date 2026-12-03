import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../../../shared/clinical/index";

import { capurroSomaticResultSchema, type CapurroSomaticInput } from "./schema";

export function evaluateCapurroSomatic(
  input: CapurroSomaticInput,
  options?: ClinicalEvaluateOptions,
) {
  return evaluateLeanCalculator(
    "idade-gestacional-por-capurro-somatico",
    input,
    capurroSomaticResultSchema,
    options,
  );
}
