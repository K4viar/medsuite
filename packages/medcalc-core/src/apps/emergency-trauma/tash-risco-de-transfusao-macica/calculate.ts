import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../shared/clinical/index";

import { tashResultSchema, type TashInput } from "./schema";

export function evaluateTash(input: TashInput, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator(
    "tash-risco-de-transfusao-macica",
    input,
    tashResultSchema,
    options,
  );
}
