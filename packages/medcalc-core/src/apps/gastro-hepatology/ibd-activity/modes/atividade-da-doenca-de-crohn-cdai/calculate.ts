import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../../../shared/clinical/index";

import { cdaiResultSchema, type CdaiInput } from "./schema";

export function evaluateCdai(input: CdaiInput, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator(
    "atividade-da-doenca-de-crohn-cdai",
    input,
    cdaiResultSchema,
    options,
  );
}
