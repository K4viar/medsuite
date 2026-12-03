import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../../../shared/clinical/index";

import { bisapResultSchema, type BisapInput } from "./schema";

export function evaluateBisap(input: BisapInput, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator(
    "bisap-mortalidade-de-pancreatite",
    input,
    bisapResultSchema,
    options,
  );
}
