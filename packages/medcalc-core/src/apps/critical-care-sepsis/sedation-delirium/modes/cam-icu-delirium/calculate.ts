import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../../../shared/clinical/index";

import { camIcuResultSchema, type CamIcuInput } from "./schema";

export function evaluateCamIcu(input: CamIcuInput, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator("cam-icu-delirium", input, camIcuResultSchema, options);
}
