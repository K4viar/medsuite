import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../../../shared/clinical/index";

import { saagResultSchema, type SaagInput } from "./schema";

export function evaluateSaag(input: SaagInput, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator(
    "gradiente-de-abumina-soro-ascite-gasa",
    input,
    saagResultSchema,
    options,
  );
}
