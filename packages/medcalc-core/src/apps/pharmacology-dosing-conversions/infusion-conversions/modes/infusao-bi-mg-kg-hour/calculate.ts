import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../../../shared/clinical/index";

import {
  pediatricMgKgHourInfusionResultSchema,
  type PediatricMgKgHourInfusionInput,
} from "./schema";

export function evaluatePediatricMgKgHourInfusion(
  input: PediatricMgKgHourInfusionInput,
  options?: ClinicalEvaluateOptions,
) {
  return evaluateLeanCalculator(
    "infusao-bi-mg-kg-hour",
    input,
    pediatricMgKgHourInfusionResultSchema,
    options,
  );
}
