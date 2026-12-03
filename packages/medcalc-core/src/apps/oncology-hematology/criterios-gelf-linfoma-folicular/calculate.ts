import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../shared/clinical/index";

import { gelfResultSchema, type GelfInput } from "./schema";

export function evaluateGelf(input: GelfInput, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator(
    "criterios-gelf-linfoma-folicular",
    input,
    gelfResultSchema,
    options,
  );
}
