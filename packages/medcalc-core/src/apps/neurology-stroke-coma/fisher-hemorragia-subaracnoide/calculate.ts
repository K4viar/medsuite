import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../shared/clinical/index";

import { fisherResultSchema, type FisherInput } from "./schema";

export function evaluateFisher(input: FisherInput, options?: ClinicalEvaluateOptions) {
  return evaluateLeanCalculator(
    "fisher-hemorragia-subaracnoide",
    input,
    fisherResultSchema,
    options,
  );
}
