import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../../../shared/clinical/index";

import { estimatedAverageGlucoseResultSchema, type EstimatedAverageGlucoseInput } from "./schema";

export function evaluateEstimatedAverageGlucose(
  input: EstimatedAverageGlucoseInput,
  options?: ClinicalEvaluateOptions,
) {
  return evaluateLeanCalculator(
    "glicemia-media-estimada-pela-hba1c",
    input,
    estimatedAverageGlucoseResultSchema,
    options,
  );
}
