import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../shared/clinical/index";

import { malignantHyperthermiaResultSchema, type MalignantHyperthermiaInput } from "./schema";

export function evaluateMalignantHyperthermia(
  input: MalignantHyperthermiaInput,
  options?: ClinicalEvaluateOptions,
) {
  return evaluateLeanCalculator(
    "hipertermia-maligna",
    input,
    malignantHyperthermiaResultSchema,
    options,
  );
}
