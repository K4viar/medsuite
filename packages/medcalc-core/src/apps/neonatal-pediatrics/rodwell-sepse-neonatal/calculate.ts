import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../shared/clinical/index";

import { rodwellSepsisResultSchema, type RodwellSepsisInput } from "./schema";

export function evaluateRodwellSepsis(
  input: RodwellSepsisInput,
  options?: ClinicalEvaluateOptions,
) {
  return evaluateLeanCalculator(
    "rodwell-sepse-neonatal",
    input,
    rodwellSepsisResultSchema,
    options,
  );
}
