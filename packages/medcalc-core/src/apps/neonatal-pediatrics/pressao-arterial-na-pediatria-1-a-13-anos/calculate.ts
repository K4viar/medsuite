import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../shared/clinical/index";

import { pediatricBloodPressureResultSchema, type PediatricBloodPressureInput } from "./schema";

export function evaluatePediatricBloodPressure(
  input: PediatricBloodPressureInput,
  options?: ClinicalEvaluateOptions,
) {
  return evaluateLeanCalculator(
    "pressao-arterial-na-pediatria-1-a-13-anos",
    input,
    pediatricBloodPressureResultSchema,
    options,
  );
}
