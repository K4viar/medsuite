import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../shared/clinical/index";

import { estimatedBloodVolumeResultSchema, type EstimatedBloodVolumeInput } from "./schema";

export function evaluateEstimatedBloodVolume(
  input: EstimatedBloodVolumeInput,
  options?: ClinicalEvaluateOptions,
) {
  return evaluateLeanCalculator(
    "volemia-estimada",
    input,
    estimatedBloodVolumeResultSchema,
    options,
  );
}
