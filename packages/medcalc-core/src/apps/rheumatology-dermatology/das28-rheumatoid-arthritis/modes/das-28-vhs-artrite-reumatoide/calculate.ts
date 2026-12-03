import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../../../shared/clinical/index";

import { das28EsrResultSchema, type Das28EsrInput } from "./schema";

export function evaluateDas28Esr(input: Das28EsrInput, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator(
    "das-28-vhs-artrite-reumatoide",
    input,
    das28EsrResultSchema,
    options,
  );
}
