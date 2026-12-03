import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../shared/clinical/index";

import { meanArterialPressureResultSchema, type MeanArterialPressureInput } from "./schema";

export function evaluateMeanArterialPressure(
  input: MeanArterialPressureInput,
  options?: ClinicalEvaluateOptions,
) {
  return evaluateLeanCalculator(
    "pressao-arterial-media-pam",
    input,
    meanArterialPressureResultSchema,
    options,
  );
}
