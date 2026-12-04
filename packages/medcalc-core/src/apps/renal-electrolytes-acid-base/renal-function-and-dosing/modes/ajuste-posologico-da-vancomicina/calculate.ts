import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../../../shared/clinical/index";

import { vancomycinAdjustmentResultSchema, type VancomycinAdjustmentInput } from "./schema";

export function evaluateVancomycinAdjustment(
  input: VancomycinAdjustmentInput,
  options?: ClinicalEvaluateOptions,
) {
  return evaluateLeanCalculator(
    "ajuste-posologico-da-vancomicina",
    input,
    vancomycinAdjustmentResultSchema,
    options,
  );
}
