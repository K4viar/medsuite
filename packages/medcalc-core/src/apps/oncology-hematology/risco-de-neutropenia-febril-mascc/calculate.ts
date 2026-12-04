import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../shared/clinical/index";

import { masccResultSchema, type MasccInput } from "./schema";

export function evaluateMascc(input: MasccInput, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator(
    "risco-de-neutropenia-febril-mascc",
    input,
    masccResultSchema,
    options,
  );
}
