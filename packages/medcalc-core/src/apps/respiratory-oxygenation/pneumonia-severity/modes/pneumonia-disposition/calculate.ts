import {
  evaluateLeanCalculator,
  type ClinicalEvaluateOptions,
} from "../../../../../shared/clinical/index";

import { pneumoniaDispositionResultSchema, type PneumoniaDispositionInput } from "./schema";

export function evaluatePneumoniaDisposition(
  input: PneumoniaDispositionInput,
  options?: ClinicalEvaluateOptions,
) {
  return evaluateLeanCalculator(
    "pneumonia-disposition",
    input,
    pneumoniaDispositionResultSchema,
    options,
  );
}
