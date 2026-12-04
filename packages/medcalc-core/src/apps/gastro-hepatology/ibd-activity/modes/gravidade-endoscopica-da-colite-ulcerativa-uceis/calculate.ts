import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../../../shared/clinical/index";

import { uceisResultSchema, type UceisInput } from "./schema";

export function evaluateUceis(input: UceisInput, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator(
    "gravidade-endoscopica-da-colite-ulcerativa-uceis",
    input,
    uceisResultSchema,
    options,
  );
}
