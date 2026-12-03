import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../../../shared/clinical/index";

import { maggicResultSchema, type MaggicInput } from "./schema";

export function evaluateMaggic(input: MaggicInput, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator(
    "maggic-insuficiencia-cardiaca",
    input,
    maggicResultSchema,
    options,
  );
}
